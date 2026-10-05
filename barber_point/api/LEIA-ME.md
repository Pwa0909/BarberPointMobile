# API do BarberPoint

A API pode funcionar de duas formas:

- **No computador:** usa `dados.json`, sem precisar criar conta em serviços externos.
- **Hospedada:** usa PostgreSQL do Supabase quando a variável `DATABASE_URL` é configurada. O Render inicia a API e o Supabase mantém os dados mesmo quando ela reinicia.

A API cria as tabelas do banco automaticamente na primeira inicialização.

## Executar localmente

1. Instale Node.js.
2. Abra um terminal nesta pasta (`api`).
3. Execute `npm install` uma vez.
4. Execute `npm start` e deixe o terminal aberto.
5. Teste `http://localhost:3000/status` no navegador.

Sem `DATABASE_URL`, a API continua usando `dados.json`.

## Hospedar com Render e Supabase

### 1. Criar o banco no Supabase

1. Crie um projeto no Supabase.
2. No painel, abra **Connect** e escolha a conexão **Session pooler**.
3. Copie a URI PostgreSQL. Ela contém usuário, endereço, porta, nome do banco e senha.
4. Trate essa URI como senha: não a coloque no código, em capturas de tela ou em mensagens públicas.

Use Session pooler porque alguns serviços de hospedagem não oferecem conexão IPv6 direta.

### 2. Enviar o projeto ao GitHub

Envie este projeto para um repositório GitHub. Não inclua `api/dados.json` nem arquivos `.env`; eles podem conter informações privadas.

### 3. Criar o serviço no Render

1. No Render, escolha **New > Blueprint** e conecte o repositório.
2. O Render encontrará o arquivo `render.yaml` na raiz do projeto.
3. Informe os valores solicitados para `DATABASE_URL`, `ADMIN_EMAIL` e `ADMIN_PASSWORD`.
4. `SESSION_SECRET` é gerada automaticamente pela configuração do Render.
5. Conclua a criação. O Render executará `npm install`, iniciará a API e verificará `/status`.

Use uma senha administrativa nova com pelo menos 12 caracteres. Não reutilize a senha de demonstração `admin1234`. O serviço hospedado só inicia se as configurações de banco, senha e sessão estiverem presentes.

Quando terminar, o Render mostrará um endereço parecido com `https://barberpoint-api.onrender.com`. Teste esse endereço acrescentando `/status`.

### 4. Importar os dados que já estão no computador (opcional)

O arquivo local não é enviado automaticamente ao Supabase. Se quiser manter contas e horários existentes, execute o importador **uma vez**, no seu computador, antes de abandonar os dados locais:

1. Configure `DATABASE_URL` no seu terminal local usando a URI do Supabase. Não escreva a URI num arquivo versionado.
2. Na pasta `api`, execute `npm run migrar-dados`.

O importador copia clientes e agendamentos, ignora a conta admin local e evita duplicar emails, IDs e horários já presentes. A conta administrativa hospedada é criada a partir de `ADMIN_EMAIL` e `ADMIN_PASSWORD` configurados no Render.

### 5. Apontar o app para o endereço público

Depois de o serviço do Render estar ativo, compile o app indicando a URL HTTPS que ele forneceu. Use o mesmo endereço também no comando Flutter se for executar em modo de desenvolvimento. Isso elimina a dependência do computador e do cabo USB. Para compilar Android, passe `API_URL` como argumento `--dart-define` com o domínio HTTPS do seu serviço.

## Acesso administrativo

O administrador entra pela mesma tela de login. A conta é criada usando `ADMIN_EMAIL` e `ADMIN_PASSWORD` configurados no Render. O painel mostra todos os agendamentos e dados de contato. A API usa tokens assinados com `SESSION_SECRET`, então a sessão continua válida após reinícios enquanto essa chave não for trocada.

Clientes criados no cadastro são sempre clientes. Eles só podem ver os próprios horários e cancelar o próprio agendamento com pelo menos 24 horas de antecedência. O administrador pode remover qualquer agendamento.

## Rotas principais

| Método | Rota | Para que serve |
| --- | --- | --- |
| GET | `/status` | Confere se a API está funcionando |
| POST | `/usuarios` | Cria uma conta com nome, email, telefone com DDD e senha |
| POST | `/login` | Confere email e senha e entrega um token de sessão |
| GET | `/agendamentos?email=...` | Lista os próprios horários do cliente autenticado |
| GET | `/agendamentos?todos=1` | Lista horários ocupados sem dados dos clientes |
| GET | `/agendamentos?painel=1&email=...` | Lista horários com nome, email e telefone, só para administrador |
| POST | `/agendamentos` | Cria um horário futuro se estiver livre |
| DELETE | `/agendamentos/ID` | Cliente cancela o próprio horário no prazo; admin pode excluir qualquer horário |

As senhas são guardadas como hash. No Render, mantenha `DATABASE_URL`, `ADMIN_PASSWORD` e `SESSION_SECRET` somente nas variáveis privadas do serviço.

## Limitações do plano gratuito

O serviço gratuito do Render pode parar quando fica sem uso e levar alguns segundos para responder quando for acordado. Os limites e as regras dos planos do Render e do Supabase podem mudar; confira-os antes de apresentar ou publicar o projeto. Para disponibilidade contínua, pode ser necessário escolher um plano pago.
