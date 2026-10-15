# BarberPoint Mobile

## Conexão com o site

O app usa a API Laravel publicada em `https://barberz.wasmer.app/api/mobile`. Cadastro, login, serviços e horários usam o mesmo banco do site; reservas feitas por qualquer um dos dois ficam visíveis no outro. É necessária conexão à internet, mas não um servidor ligado no computador.

A API está publicada e seu endpoint de status responde em `https://barberz.wasmer.app/api/mobile/status`. As migrations da API são executadas pelo deployment do site.

## Gerar o APK

Na pasta `barber_point`, execute `flutter build apk --release --dart-define=API_URL=https://barberz.wasmer.app`. O arquivo resultante será `build/app/outputs/flutter-apk/app-release.apk`.

O projeto está configurado com assinatura de depuração para facilitar a instalação de teste. Para publicar na Play Store, configure uma chave de assinatura de release própria.
