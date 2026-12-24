# app_music

Gerenciador e player de música por pastas, para uso pessoal da família.
As regras do projeto e as fases estão em [ESPECIFICACAO.md](ESPECIFICACAO.md).

## Rodar

    flutter pub get
    flutter run -d windows   # ou: linux

No Windows, os plugins exigem o Modo de Desenvolvedor ligado
(`start ms-settings:developers`). No Ubuntu, o player precisa do libmpv:
`sudo apt install libmpv-dev mpv`.

## Conferir

    flutter analyze
    flutter test

## Organização

- `lib/arquivos`: leitura e mudanças no disco, regras de nomes e estado da árvore
- `lib/player`: fila e reprodução; o `media_kit` fica só em
  `motor_media_kit.dart`
- `lib/organizacao`: renomeia e move mantendo disco, player, fila e árvore de
  acordo
- `lib/preferencias`: o que é lembrado entre aberturas
- `lib/interface`: telas; o que é só do computador fica em `computador`
