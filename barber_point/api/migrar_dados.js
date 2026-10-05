const fs = require('node:fs/promises');
const path = require('node:path');
const { Pool } = require('pg');

async function migrarDadosLocais() {
  if (!process.env.DATABASE_URL) {
    throw new Error('Defina DATABASE_URL antes de iniciar a migração.');
  }

  const arquivo = process.env.DATA_FILE || path.join(__dirname, 'dados.json');
  const dados = JSON.parse(await fs.readFile(arquivo, 'utf8'));
  const banco = new Pool({
    connectionString: process.env.DATABASE_URL,
    ssl: { rejectUnauthorized: false },
    max: 2,
  });

  try {
    await banco.query(`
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
    await banco.query(`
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

    let clientesImportados = 0;
    for (const usuario of dados.usuarios || []) {
      // A conta administrativa local é substituída pela configurada no Render.
      if (usuario.tipo === 'admin') continue;
      await banco.query(
        `INSERT INTO usuarios
         (id, nome, email, telefone, password_salt, password_hash, tipo)
         VALUES ($1, $2, $3, $4, $5, $6, 'cliente')
         ON CONFLICT (email) DO NOTHING`,
        [
          usuario.id,
          usuario.nome,
          usuario.email.toLowerCase(),
          usuario.telefone || '',
          usuario.sal,
          usuario.hash,
        ],
      );
      clientesImportados++;
    }

    let agendamentosImportados = 0;
    for (const agendamento of dados.agendamentos || []) {
      if (!agendamento.email) continue;
      const resultado = await banco.query(
        `INSERT INTO agendamentos (id, servico, data, hora, email)
         VALUES ($1, $2, $3, $4, $5)
         ON CONFLICT DO NOTHING`,
        [
          agendamento.id,
          agendamento.servico,
          agendamento.data,
          agendamento.hora,
          agendamento.email.toLowerCase(),
        ],
      );
      if (resultado.rowCount > 0) agendamentosImportados++;
    }

    console.log(`Migração concluída: ${clientesImportados} clientes verificados e ${agendamentosImportados} agendamentos importados.`);
  } finally {
    await banco.end();
  }
}

migrarDadosLocais().catch((erro) => {
  console.error('Não foi possível migrar os dados:', erro.message);
  process.exitCode = 1;
});
