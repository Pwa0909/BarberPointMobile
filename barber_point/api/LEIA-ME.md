# API usada pelo aplicativo

Esta pasta contém uma API Node.js antiga, independente do site. **Ela não é usada pelo app atual** e grava dados em `dados.json` ou em um banco PostgreSQL separado; portanto, iniciar ou publicar essa API não sincroniza dados com a barbearia.

O app nativo usa a API Laravel do repositório Barbez, publicada em `https://barberz.wasmer.app/api/mobile`. Essa API compartilha o banco já usado pelo site para clientes, serviços, horários disponíveis e reservas. A URL de saúde é `https://barberz.wasmer.app/api/mobile/status`.

As rotas de login/cadastro são `POST /login` e `POST /usuarios`. Serviços, horários e reservas usam `GET /servicos`, `GET /agendamentos`, `POST /agendamentos` e `DELETE /agendamentos/{id}`. As rotas de dados exigem token Bearer emitido pelo login.

Para recompilar o APK, use `flutter build apk --release --dart-define=API_URL=https://barberz.wasmer.app` na pasta Flutter. Não use `localhost` no APK instalado no telefone.
