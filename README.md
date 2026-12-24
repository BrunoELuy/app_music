# app_music

Gerenciador e player de música por pastas, para uso pessoal da família.
As regras do projeto e as fases estão em [ESPECIFICACAO.md](ESPECIFICACAO.md).

## Rodar

    flutter pub get
    flutter run -d windows   # ou: linux

No Windows, os plugins exigem o Modo de Desenvolvedor ligado
(`start ms-settings:developers`).

## Conferir

    flutter analyze
    flutter test

## Organização

- `lib/arquivos`: leitura do disco, ordem e estado da árvore
- `lib/preferencias`: o que é lembrado entre aberturas
- `lib/interface`: telas; o que é só do computador fica em `computador`
