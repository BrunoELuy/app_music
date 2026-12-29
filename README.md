# App Music

Gerenciador e player de música por pastas, para uso pessoal da família.
Como usar: [guia de uma página](guia/guia.html), feito para imprimir em A4.
As regras do projeto e as fases estão em [ESPECIFICACAO.md](ESPECIFICACAO.md).

## Rodar

    flutter pub get
    flutter run -d windows   # ou: linux

No Windows, os plugins exigem o Modo de Desenvolvedor ligado
(`start ms-settings:developers`). No Ubuntu, o player precisa do libmpv:
`sudo apt install libmpv-dev mpv`.

No celular (Android 11 ou mais novo), ligado por USB com a depuração ativada:

    flutter run --release

Na primeira abertura, o aplicativo pede acesso a todos os arquivos, para poder
renomear e mover músicas copiadas pelo computador. As músicas ficam na pasta
`Music` do celular ou do cartão de memória.

No emulador do Android, os vídeos e as capas não aparecem, só o som: ele não
aceita a saída de vídeo do libmpv. Em nenhum Android aparecem capas em PNG,
porque o libmpv do `media_kit` vem sem o leitor delas; a música toca igual.

## Entregar uma versão

1. Aumente a versão no `pubspec.yaml`, inclusive o número depois do `+`: o
   Android só atualiza se ele crescer.
2. Celular: gere o APK neste computador, onde está a chave de assinatura. Ele
   sai em `build/app/outputs/flutter-apk`.

       flutter build apk --release --target-platform android-arm64

3. Windows: o GitHub Actions gera o instalador a cada envio e o publica quando
   recebe uma marca com a mesma versão:

       git tag v1.0.0
       git push origin v1.0.0

O endereço e a senha da chave ficam em `android/key.properties`, que nunca vai
para o repositório. Guarde uma cópia da chave e desse arquivo fora do
computador: sem eles, só dá para atualizar o aplicativo desinstalando antes.
Sem o arquivo, o APK sai com a assinatura de desenvolvimento, só para testes.

## Conferir

    flutter analyze
    flutter test

## Organização

- `lib/arquivos`: leitura e mudanças no disco, regras de nomes e estado da árvore
- `lib/player`: fila e reprodução; o `media_kit` fica só em
  `motor_media_kit.dart`, e a notificação do celular, em `segundo_plano.dart`
- `lib/organizacao`: renomeia e move mantendo disco, player, fila e árvore de
  acordo
- `lib/pesquisa`: procura músicas pelo nome em todas as pastas
- `lib/preferencias`: o que é lembrado entre aberturas
- `lib/interface`: telas; o que é de um layout só fica em `computador` ou em
  `celular`
- `android/.../MainActivity.kt`: o que só o Android sabe fazer, chamado por
  `lib/arquivos/aparelho.dart`
- `windows/instalador`: instalador do Windows, feito com o Inno Setup
- `guia`: o guia da família; as fotos usam músicas inventadas
