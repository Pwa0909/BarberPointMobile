const http = require('node:http');
const crypto = require('node:crypto');
const fs = require('node:fs/promises');
const path = require('node:path');
const { Pool } = require('pg');

const porta = Number(process.env.PORT || 3000);
const arquivoDados = process.env.DATA_FILE || path.join(__dirname, 'dados.json');
const usarBanco = Boolean(process.env.DATABASE_URL);
const chaveSessao = process.env.SESSION_SECRET || crypto.randomBytes(32).toString('hex');
const pool = usarBanco
  ? new Pool({
      connectionString: process.env.DATABASE_URL,
      ssl: { rejectUnauthorized: false },
      max: 5,
    })
  : null;

async function lerDados() {
  try {
    return JSON.parse(await fs.readFile(arquivoDados, 'utf8'));
  } catch (erro) {
    if (erro.code !== 'ENOENT') throw erro;
    const dados = { usuarios: [], agendamentos: [] };
    await gravarDados(dados);
    return dados;
  }
}

async function gravarDados(dados) {
  await fs.writeFile(arquivoDados, JSON.stringify(dados, null, 2));
}

async function prepararBanco() {
  await pool.query(`
    CREATE TABLE IF NOT EXISTS usuarios (
      id UUID PRIMARY KEY,
      nome TEXT NOT NULL,
      email TEXT NOT NULL UNIQUE,
      telefone TEXT NOT NULL DEFAULT '',
      password_salt TEXT NOT NULL,
      password_hash TEXT NOT NULL,
      tipo TEXT NOT NULL DEFAULT 'cliente'
    )
  `);
  await pool.query(`
    CREATE TABLE IF NOT EXISTS agendamentos (
      id UUID PRIMARY KEY,
      servico TEXT NOT NULL,
      data TEXT NOT NULL,
      hora TEXT NOT NULL,
      email TEXT NOT NULL REFERENCES usuarios(email) ON DELETE CASCADE,
      criado_em TIMESTAMPTZ NOT NULL DEFAULT NOW(),
      CONSTRAINT horario_agendamento_unico UNIQUE (data, hora)
    )
  `);
}

function responder(resposta, status, dados) {
  resposta.writeHead(status, {
    'Content-Type': 'application/json; charset=utf-8',
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Headers': 'Content-Type, Authorization',
    'Access-Control-Allow-Methods': 'GET, POST, DELETE, OPTIONS',
  });
  resposta.end(JSON.stringify(dados));
}

function lerCorpo(requisicao) {
  return new Promise((resolve, reject) => {
    let corpo = '';
    requisicao.on('data', (parte) => {
      corpo += parte;
      if (corpo.length > 100_000) reject(new Error('Dados enviados muito grandes.'));
    });
    requisicao.on('end', () => {
      try {
        resolve(JSON.parse(corpo || '{}'));
      } catch {
        reject(new Error('Envie os dados no formato JSON.'));
      }
    });
    requisicao.on('error', reject);
  });
}

function criarHash(senha, sal = crypto.randomBytes(16).toString('hex')) {
  const hash = crypto.scryptSync(senha, sal, 64).toString('hex');
  return { sal, hash };
}

function converterDataHora(data, hora) {
  const partesData = /^(\d{2})\/(\d{2})\/(\d{4})$/.exec(data);
  const partesHora = /^(\d{2}):(\d{2})$/.exec(hora);
  if (!partesData || !partesHora) return null;

  const dia = Number(partesData[1]);
  const mes = Number(partesData[2]);
  const ano = Number(partesData[3]);
  const horas = Number(partesHora[1]);
  const minutos = Number(partesHora[2]);
  if (horas > 23 || minutos > 59) return null;

  const dataHora = new Date(ano, mes - 1, dia, horas, minutos);
  if (
    dataHora.getFullYear() !== ano ||
    dataHora.getMonth() !== mes - 1 ||
    dataHora.getDate() !== dia
  ) {
    return null;
  }
  return dataHora;
}

function criarToken(idUsuario) {
  const dados = Buffer.from(
    JSON.stringify({ id: idUsuario, expira: Date.now() + 7 * 24 * 60 * 60 * 1000 }),
  ).toString('base64url');
  const assinatura = crypto
    .createHmac('sha256', chaveSessao)
    .update(dados)
    .digest('base64url');
  return `${dados}.${assinatura}`;
}

function idDoToken(requisicao) {
  const autorizacao = requisicao.headers.authorization || '';
  if (!autorizacao.startsWith('Bearer ')) return null;

  const token = autorizacao.slice('Bearer '.length);
  const [dados, assinatura] = token.split('.');
  if (!dados || !assinatura) return null;

  const assinaturaEsperada = crypto
    .createHmac('sha256', chaveSessao)
    .update(dados)
    .digest('base64url');
  const recebida = Buffer.from(assinatura);
  const esperada = Buffer.from(assinaturaEsperada);
  if (recebida.length !== esperada.length || !crypto.timingSafeEqual(recebida, esperada)) {
    return null;
  }

  try {
    const conteudo = JSON.parse(Buffer.from(dados, 'base64url').toString());
    return conteudo.expira > Date.now() ? conteudo.id : null;
  } catch {
    return null;
  }
}

async function buscarUsuarioPorEmail(email) {
  const normalizado = String(email).toLowerCase();
  if (usarBanco) {
    const resultado = await pool.query(
      `SELECT id::text, nome, email, telefone, password_salt AS sal,
              password_hash AS hash, tipo
       FROM usuarios WHERE email = $1`,
      [normalizado],
    );
    return resultado.rows[0] || null;
  }
  const dados = await lerDados();
  return dados.usuarios.find((usuario) => usuario.email === normalizado) || null;
}

async function buscarUsuarioPorId(id) {
  if (usarBanco) {
    const resultado = await pool.query(
      `SELECT id::text, nome, email, telefone, password_salt AS sal,
              password_hash AS hash, tipo
       FROM usuarios WHERE id = $1`,
      [id],
    );
    return resultado.rows[0] || null;
  }
  const dados = await lerDados();
  return dados.usuarios.find((usuario) => usuario.id === id) || null;
}

async function usuarioDaRequisicao(requisicao) {
  const id = idDoToken(requisicao);
  return id ? buscarUsuarioPorId(id) : null;
}

async function salvarUsuario(usuario) {
  if (usarBanco) {
    await pool.query(
      `INSERT INTO usuarios
       (id, nome, email, telefone, password_salt, password_hash, tipo)
       VALUES ($1, $2, $3, $4, $5, $6, $7)`,
      [usuario.id, usuario.nome, usuario.email, usuario.telefone, usuario.sal,
        usuario.hash, usuario.tipo],
    );
    return;
  }
  const dados = await lerDados();
  dados.usuarios.push(usuario);
  await gravarDados(dados);
}

async function tornarAdministrador(usuario) {
  if (usarBanco) {
    await pool.query('UPDATE usuarios SET tipo = $1 WHERE id = $2', ['admin', usuario.id]);
    return;
  }
  const dados = await lerDados();
  const existente = dados.usuarios.find((item) => item.id === usuario.id);
  if (existente) existente.tipo = 'admin';
  await gravarDados(dados);
}

async function prepararAdministrador() {
  let email = process.env.ADMIN_EMAIL;
  let senha = process.env.ADMIN_PASSWORD;
  if (usarBanco && (!email || !senha || senha.length < 12)) {
    throw new Error('Configure ADMIN_EMAIL e uma ADMIN_PASSWORD com pelo menos 12 caracteres.');
  }
  email = (email || 'admin@barberpoint.com').trim().toLowerCase();
  senha = senha || 'admin1234';

  let administrador = await buscarUsuarioPorEmail(email);
  if (!administrador) {
    administrador = {
      id: crypto.randomUUID(),
      nome: 'Administrador',
      email,
      telefone: '',
      ...criarHash(senha),
      tipo: 'admin',
    };
    await salvarUsuario(administrador);
    console.log(`Conta de administrador preparada para ${email}.`);
    return;
  }

  if (usarBanco) {
    const credencial = criarHash(senha);
    await pool.query(
      `UPDATE usuarios
       SET tipo = 'admin', password_salt = $1, password_hash = $2
       WHERE id = $3`,
      [credencial.sal, credencial.hash, administrador.id],
    );
  } else if (administrador.tipo !== 'admin') {
    await tornarAdministrador(administrador);
  }
}

async function listarAgendamentos({ email, todos, painelAdmin }) {
  if (usarBanco) {
    if (painelAdmin) {
      const resultado = await pool.query(
        `SELECT a.id::text, a.servico, a.data, a.hora, a.email,
                COALESCE(u.nome, 'Nome não informado') AS "nomeCliente",
                COALESCE(u.telefone, 'Telefone não informado') AS telefone
         FROM agendamentos a
         LEFT JOIN usuarios u ON u.email = a.email
         ORDER BY a.criado_em DESC`,
      );
      return resultado.rows;
    }

    const resultado = todos
      ? await pool.query(
          'SELECT id::text, servico, data, hora FROM agendamentos ORDER BY criado_em DESC',
        )
      : await pool.query(
          'SELECT id::text, servico, data, hora FROM agendamentos WHERE email = $1 ORDER BY criado_em DESC',
          [email],
        );
    return resultado.rows;
  }

  const dados = await lerDados();
  const lista = todos || painelAdmin
    ? dados.agendamentos
    : dados.agendamentos.filter((item) => item.email === email);
  if (painelAdmin) {
    return lista.map((agendamento) => {
      const cliente = dados.usuarios.find((usuario) => usuario.email === agendamento.email);
      return {
        ...agendamento,
        nomeCliente: cliente?.nome || 'Nome não informado',
        telefone: cliente?.telefone || 'Telefone não informado',
      };
    });
  }
  return lista.map(({ email: _email, ...item }) => item);
}

async function criarAgendamento(agendamento) {
  if (usarBanco) {
    try {
      await pool.query(
        `INSERT INTO agendamentos (id, servico, data, hora, email)
         VALUES ($1, $2, $3, $4, $5)`,
        [agendamento.id, agendamento.servico, agendamento.data,
          agendamento.hora, agendamento.email],
      );
      return true;
    } catch (erro) {
      if (erro.code === '23505') return false;
      throw erro;
    }
  }

  const dados = await lerDados();
  if (dados.agendamentos.some((item) => item.data === agendamento.data && item.hora === agendamento.hora)) {
    return false;
  }
  dados.agendamentos.unshift(agendamento);
  await gravarDados(dados);
  return true;
}

async function buscarAgendamentoPorId(id) {
  if (usarBanco) {
    const resultado = await pool.query(
      'SELECT id::text, servico, data, hora, email FROM agendamentos WHERE id = $1',
      [id],
    );
    return resultado.rows[0] || null;
  }
  const dados = await lerDados();
  return dados.agendamentos.find((item) => item.id === id) || null;
}

async function excluirAgendamento(id) {
  if (usarBanco) {
    const resultado = await pool.query('DELETE FROM agendamentos WHERE id = $1', [id]);
    return resultado.rowCount > 0;
  }
  const dados = await lerDados();
  const indice = dados.agendamentos.findIndex((item) => item.id === id);
  if (indice < 0) return false;
  dados.agendamentos.splice(indice, 1);
  await gravarDados(dados);
  return true;
}

const servidor = http.createServer(async (requisicao, resposta) => {
  resposta.setHeader('Access-Control-Allow-Origin', '*');
  resposta.setHeader('Access-Control-Allow-Headers', 'Content-Type, Authorization');
  resposta.setHeader('Access-Control-Allow-Methods', 'GET, POST, DELETE, OPTIONS');

  if (requisicao.method === 'OPTIONS') {
    resposta.writeHead(204);
    resposta.end();
    return;
  }

  const url = new URL(requisicao.url, `http://${requisicao.headers.host}`);

  try {
    if (requisicao.method === 'GET' && url.pathname === '/status') {
      responder(resposta, 200, { mensagem: 'API BarberPoint funcionando.' });
      return;
    }

    if (requisicao.method === 'POST' && url.pathname === '/usuarios') {
      const { nome, email, telefone, senha } = await lerCorpo(requisicao);
      const numeroTelefone = String(telefone || '');
      if (!nome || !email || !senha || senha.length < 4 || !/^\d{10,11}$/.test(numeroTelefone)) {
        responder(resposta, 400, {
          erro: 'Informe nome, email, telefone com DDD e senha com pelo menos 4 caracteres.',
        });
        return;
      }

      const emailNormalizado = email.trim().toLowerCase();
      if (await buscarUsuarioPorEmail(emailNormalizado)) {
        responder(resposta, 409, { erro: 'Já existe uma conta com esse email.' });
        return;
      }

      const credencial = criarHash(senha);
      const usuario = {
        id: crypto.randomUUID(),
        nome: nome.trim(),
        email: emailNormalizado,
        telefone: numeroTelefone,
        ...credencial,
        tipo: 'cliente',
      };
      try {
        await salvarUsuario(usuario);
      } catch (erro) {
        if (erro.code === '23505') {
          responder(resposta, 409, { erro: 'Já existe uma conta com esse email.' });
          return;
        }
        throw erro;
      }
      responder(resposta, 201, { id: usuario.id, nome: usuario.nome, email: usuario.email });
      return;
    }

    if (requisicao.method === 'POST' && url.pathname === '/login') {
      const { email, senha } = await lerCorpo(requisicao);
      const usuario = await buscarUsuarioPorEmail(email);
      if (!usuario || !senha) {
        responder(resposta, 401, { erro: 'Email ou senha incorretos.' });
        return;
      }

      const informado = Buffer.from(criarHash(senha, usuario.sal).hash, 'hex');
      const salvo = Buffer.from(usuario.hash, 'hex');
      if (informado.length !== salvo.length || !crypto.timingSafeEqual(informado, salvo)) {
        responder(resposta, 401, { erro: 'Email ou senha incorretos.' });
        return;
      }

      responder(resposta, 200, {
        id: usuario.id,
        nome: usuario.nome,
        email: usuario.email,
        tipo: usuario.tipo || 'cliente',
        token: criarToken(usuario.id),
      });
      return;
    }

    if (requisicao.method === 'GET' && url.pathname === '/agendamentos') {
      const todos = url.searchParams.get('todos') === '1';
      const painelAdmin = url.searchParams.get('painel') === '1';
      const usuario = await usuarioDaRequisicao(requisicao);
      if (!usuario) {
        responder(resposta, 401, { erro: 'Entre na sua conta novamente.' });
        return;
      }
      if (painelAdmin && usuario.tipo !== 'admin') {
        responder(resposta, 403, { erro: 'Acesso permitido apenas ao administrador.' });
        return;
      }

      const agendamentos = await listarAgendamentos({
        email: usuario.email,
        todos,
        painelAdmin,
      });
      responder(resposta, 200, agendamentos);
      return;
    }

    if (requisicao.method === 'POST' && url.pathname === '/agendamentos') {
      const { servico, data, hora } = await lerCorpo(requisicao);
      const usuario = await usuarioDaRequisicao(requisicao);
      if (!usuario) {
        responder(resposta, 401, { erro: 'Entre na sua conta novamente.' });
        return;
      }
      if (!servico || !data || !hora) {
        responder(resposta, 400, { erro: 'Informe serviço, data e horário.' });
        return;
      }

      const dataHora = converterDataHora(data, hora);
      if (!dataHora) {
        responder(resposta, 400, { erro: 'Data ou horário inválido.' });
        return;
      }
      if (dataHora.getTime() <= Date.now()) {
        responder(resposta, 400, { erro: 'Não é possível agendar um horário que já passou.' });
        return;
      }

      const agendamento = {
        id: crypto.randomUUID(),
        servico,
        data,
        hora,
        email: usuario.email,
      };
      if (!(await criarAgendamento(agendamento))) {
        responder(resposta, 409, { erro: 'Este horário já está ocupado.' });
        return;
      }

      const { email: _email, ...respostaAgendamento } = agendamento;
      responder(resposta, 201, respostaAgendamento);
      return;
    }

    const caminhoAgendamento = url.pathname.match(/^\/agendamentos\/([^/]+)$/);
    if (requisicao.method === 'DELETE' && caminhoAgendamento) {
      const usuario = await usuarioDaRequisicao(requisicao);
      if (!usuario) {
        responder(resposta, 401, { erro: 'Entre na sua conta novamente.' });
        return;
      }

      const agendamento = await buscarAgendamentoPorId(caminhoAgendamento[1]);
      if (!agendamento || (usuario.tipo !== 'admin' && agendamento.email !== usuario.email)) {
        responder(resposta, 404, { erro: 'Agendamento não encontrado.' });
        return;
      }
      if (usuario.tipo !== 'admin') {
        const dataHora = converterDataHora(agendamento.data, agendamento.hora);
        const horasRestantes = dataHora
          ? (dataHora.getTime() - Date.now()) / (60 * 60 * 1000)
          : 0;
        if (horasRestantes < 24) {
          responder(resposta, 403, {
            erro: 'Para cancelar com menos de 24 horas, entre em contato pelo telefone 37 998733370.',
          });
          return;
        }
      }

      if (!(await excluirAgendamento(agendamento.id))) {
        responder(resposta, 404, { erro: 'Agendamento não encontrado.' });
        return;
      }
      responder(resposta, 200, { mensagem: 'Agendamento removido.' });
      return;
    }

    responder(resposta, 404, { erro: 'Rota não encontrada.' });
  } catch (erro) {
    const status = erro.message.includes('JSON') || erro.message.includes('grandes') ? 400 : 500;
    responder(resposta, status, { erro: status === 400 ? erro.message : 'Erro interno da API.' });
    if (status === 500) console.error(erro);
  }
});

async function iniciar() {
  if (usarBanco) {
    if (!process.env.SESSION_SECRET) {
      throw new Error('Configure SESSION_SECRET antes de iniciar a API hospedada.');
    }
    await prepararBanco();
  }
  await prepararAdministrador();
  servidor.listen(porta, '0.0.0.0', () => {
    console.log(`API BarberPoint disponível na porta ${porta}.`);
  });
}

iniciar().catch((erro) => {
  console.error('Não foi possível iniciar a API:', erro.message);
  process.exitCode = 1;
});

process.on('SIGTERM', () => {
  servidor.close(() => {
    if (pool) pool.end().finally(() => process.exit(0));
    else process.exit(0);
  });
});
