# app_music

Gerenciador e player de música por pastas, para uso pessoal da família.
As regras do projeto e as fases estão em [ESPECIFICACAO.md](ESPECIFICACAO.md).

## Rodar

    flutter pub get
    flutter run -d windows   # ou: linux

No Windows, os plugins exigem o Modo de Desenvolvedor ligado
(`start ms-settings:developers`). No Ubuntu, o player precisa do libmpv:
`sudo apt install libmpv-dev mpv`.

No celular (Android 11 ou mais novo), ligado por USB com a depuração ativada:

    flutter run --release

Para gerar o arquivo de instalação:

    flutter build apk --release --target-platform android-arm64

Na primeira abertura, o aplicativo pede acesso a todos os arquivos, para poder
renomear e mover músicas copiadas pelo computador. As músicas ficam na pasta
`Music` do celular ou do cartão de memória.

No emulador do Android, os vídeos e as capas não aparecem, só o som: ele não
aceita a saída de vídeo do libmpv. Em nenhum Android aparecem capas em PNG,
porque o libmpv do `media_kit` vem sem o leitor delas; a música toca igual.

## Conferir

    flutter analyze
    flutter test

## Organização

- `lib/arquivos`: leitura e mudanças no disco, regras de nomes e estado da árvore
- `lib/player`: fila e reprodução; o `media_kit` fica só em
  `motor_media_kit.dart`, e a notificação do celular, em `segundo_plano.dart`
- `lib/organizacao`: renomeia e move mantendo disco, player, fila e árvore de
  acordo
- `lib/preferencias`: o que é lembrado entre aberturas
- `lib/interface`: telas; o que é de um layout só fica em `computador` ou em
  `celular`
- `android/.../MainActivity.kt`: o que só o Android sabe fazer, chamado por
  `lib/arquivos/aparelho.dart`
