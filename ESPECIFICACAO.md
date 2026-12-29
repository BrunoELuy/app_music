# app_music: especificação

Gerenciador e player de música por pastas, para uso pessoal da família. Um único código em **Flutter**, com layouts diferentes para computador e celular.

## Como trabalhar neste projeto

1. Leia este arquivo inteiro antes de escrever código.
2. Verifique o que já existe na pasta. Se ela estiver vazia, crie o projeto Flutter aqui dentro (plataformas: `windows`, `linux`, `android`). Se já houver algo, pergunte antes de sobrescrever.
3. Rode `flutter doctor` e resolva o que faltar. O desenvolvimento é no Ubuntu.
4. Confira no pub.dev as versões atuais dos pacotes. Não confie em versões de memória.
5. Trabalhe uma fase por vez. Ao fim de cada fase, rode `flutter analyze` e os testes, diga como testar à mão e espere o ok antes de seguir.
6. Durante o desenvolvimento, use uma **pasta de teste com cópias** de músicas, nunca a coleção original.

## Onde vai rodar

| Alvo | Uso |
|---|---|
| Windows | Computador do usuário final |
| Android (Moto G75 5G) | Celular do usuário final |
| Linux (Ubuntu) | Desenvolvimento e testes do layout de computador |

O usuário final não é técnico: textos em português do Brasil, letras legíveis, botões grandes e mensagens de erro que digam o que fazer.

## Tecnologia

- **Reprodução de áudio e vídeo:** `media_kit`, `media_kit_video` e `media_kit_libs_video` (não misturar com `media_kit_libs_audio`). No Ubuntu, conferir na documentação do pacote as dependências de sistema do libmpv.
- **Tocar em segundo plano e controles na notificação (Android):** `audio_service`, ligado ao player do `media_kit`.
- **Escolher pasta no computador:** `file_selector` ou `file_picker`.
- **Guardar preferências:** `shared_preferences`.
- **Estado:** Riverpod, ou outra solução simples, desde que a lógica fique fora dos widgets.

Separar em camadas: `arquivos` (listar, renomear, mover), `player` (reprodução e fila) e `interface` (computador e celular). As duas interfaces usam a mesma lógica.

## Escolha do layout

- Windows e Linux: layout de computador. Android: layout de celular.
- Se a janela do computador ficar estreita (menos de uns 700 px), usar o layout de celular, mantendo mouse e teclado.

---

## Layout de computador

Uma tela dividida em duas, com um separador vertical arrastável.

### Barra superior
- Botão **Selecionar pasta**.
- Nome da pasta aberta e botão de atualizar.

### Lado esquerdo: árvore de pastas (estilo VS Code)
- Cada pasta tem um **+** à esquerda. Aberta, vira **−**.
- Clicar no **+** ou no **nome** da pasta faz a mesma coisa: abre ou fecha.
- Cada nível fica recuado para a direita, com linhas-guia.
- Pastas têm ícone de pasta. Músicas têm ícone de tocar; vídeos têm ícone próprio.
- Mostrar pastas e arquivos `.mp3` e `.mp4` (extensão em maiúsculas ou minúsculas). Pastas primeiro, depois arquivos, em ordem natural ("2" antes de "10").
- Carregar o conteúdo só quando a pasta for aberta, para funcionar bem com milhares de arquivos.
- **Três pontinhos na música:** Tocar agora, Tocar a seguir, Adicionar à fila, Renomear, Mover para...
- **Três pontinhos na pasta:** Adicionar tudo à fila, Renomear, Mover para...
- **Botão direito** no nome: abre o mesmo menu.
- **F2** no item selecionado: renomeia ali mesmo na linha. Enter confirma, Esc cancela.
- **Arrastar** música ou pasta para dentro de outra pasta. Destacar o destino e abrir a pasta fechada se o mouse parar em cima dela.

### Pesquisa (computador e celular)
- Barra **Pesquisar música** em cima da árvore. Filtra enquanto a pessoa digita, 250 milésimos de segundo depois da última letra.
- Procura no nome das músicas e dos vídeos de todas as pastas, inclusive das fechadas. O nome precisa ter todas as palavras escritas, em qualquer ordem e mesmo incompletas, sem diferenciar maiúsculas nem acentos.
- O resultado é uma lista com o nome e a pasta de cada música. Clicar toca; os três pontinhos têm as opções da árvore e **Ir para o local**.
- O **X**, o Esc e o voltar do Android saem da pesquisa, e a árvore volta como estava. Ctrl+F leva à barra.

### Lado direito: player e fila
- Se o arquivo for `.mp4` com vídeo, mostrar o vídeo, ajustado ao tamanho do painel e sem distorcer, com opção de tela cheia. Se for só áudio, mostrar nome e capa, se houver.
- Controles: tocar/pausar, anterior, próxima, reiniciar a música, barra de progresso com tempos, volume e mudo.
- **Fila** abaixo do player, com a faixa atual destacada:
  - clicar toca aquela faixa;
  - arrastar muda a ordem;
  - remover da fila (não apaga o arquivo);
  - três pontinhos: **Ir para o local**, Mover para o início, Mover para o final, Remover da fila.
- **Ir para o local:** abre as pastas necessárias na árvore, rola até a música e a destaca.

### Separador
- Arrastável, com largura mínima dos dois lados e cursor de redimensionar.
- A posição é lembrada na próxima abertura.

### Ao abrir o aplicativo
- Primeira vez: tela vazia com um botão grande **Selecionar pasta**.
- Depois: abre na última pasta selecionada. Se ela não existir mais (um pendrive removido, por exemplo), avisar e oferecer escolher outra.

---

## Layout de celular

- Duas telas com navegação inferior: **Pastas** e **Tocando** (player e fila).
- **Mini player** fixo embaixo na tela de Pastas; tocar nele abre a tela Tocando.
- Pastas em árvore, com a mesma lógica de + e −, recuo menor e linhas altas o bastante para o dedo.
- Já abre na pasta **Music** do aparelho. O Moto G75 aceita cartão microSD: se houver uma pasta Music no cartão, mostrar também.
- Vídeo no topo da tela Tocando, com opção de tela cheia na horizontal.
- **Segurar o dedo** seleciona o item e, se a pessoa arrastar, move. O menu fica nos três pontinhos, incluindo **Mover para...**, que abre um seletor de pastas.
- **Ir para o local** muda para a tela Pastas e destaca a música.
- O botão voltar do Android fecha primeiro o que estiver aberto, sem parar a música.
- O volume é o do próprio aparelho; manter o botão de mudo.

### Permissões no Android
- Pedir `MANAGE_EXTERNAL_STORAGE` ("acesso a todos os arquivos"), porque o app renomeia e move arquivos criados por outros apps. Antes de abrir a tela de configurações do sistema, explicar em uma frase o motivo.
- Se a pessoa negar, mostrar uma tela com explicação e botão para tentar de novo, sem travar.
- Depois de renomear ou mover, avisar o MediaStore para que outros players vejam a mudança.
- O app não será publicado na Play Store. Se isso mudar, rever esta permissão.

### Tocar em segundo plano
- Continuar tocando com a tela apagada ou em outro app, com controles na notificação e na tela de bloqueio.
- Usar serviço em primeiro plano do tipo `mediaPlayback`, iniciado por uma ação da pessoa. O Android 17 é mais rígido com áudio em segundo plano, então conferir a documentação atual.
- Pausar em ligações e quando o fone for desconectado. Responder aos botões do fone.
- Para `.mp4` em segundo plano, continuar só o áudio.

---

## Regras para renomear e mover

Estas ações alteram os arquivos reais no disco. Perder música não é aceitável.

- **Nunca sobrescrever.** Se já existir um item com o mesmo nome no destino, avisar e oferecer manter os dois com outro nome ou cancelar.
- Ao renomear, editar só o nome e preservar a extensão.
- Recusar nomes vazios ou inválidos no Windows (`\ / : * ? " < > |`, nomes reservados, ponto ou espaço no final), em todas as plataformas.
- Tratar mudanças só de maiúsculas e minúsculas, que podem falhar em sistemas que não as diferenciam.
- Impedir mover uma pasta para dentro dela mesma ou de uma subpasta sua.
- Entre discos diferentes (memória interna e cartão, por exemplo): copiar, conferir o tamanho e só então apagar o original.
- Depois de cada ação, mostrar um aviso com **Desfazer**.
- Atualizar os caminhos na fila, inclusive quando uma pasta inteira mudar de nome ou lugar.
- Se o arquivo estiver tocando e o sistema bloquear a mudança (comum no Windows), soltar o arquivo, fazer a mudança e retomar no mesmo ponto.
- **O aplicativo não tem opção de apagar arquivos.**

## Decisões assumidas (podem mudar)

- **Clicar numa música** toca na hora, colocando-a logo depois da faixa atual, sem limpar a fila.
- **Soltar uma música em cima de outra** move para a pasta onde a outra está.
- **Anterior** volta ao início se a faixa passou de 3 segundos; antes disso, vai para a faixa anterior.
- **No fim da fila**, a reprodução para.
- **Fila, faixa atual e volume** são lembrados ao reabrir, com a música pausada.
- **Arquivo que falha ao tocar** é marcado na fila e o app segue para o próximo.

---

## Fases

### Fase 1: árvore no computador
Selecionar pasta, árvore com + e −, separador, lembrar última pasta e posição do separador.
**Pronto quando:** abre uma pasta com subpastas, navega sem travar e, ao reabrir, volta para a mesma pasta.

### Fase 2: player e fila no computador
Tocar `.mp3` e `.mp4` com vídeo, todos os controles, fila completa, Ir para o local.
**Pronto quando:** monta uma fila misturando mp3 e mp4, reordena, remove e localiza uma música na árvore.

### Fase 3: renomear e mover
F2, botão direito, arrastar, desfazer e todas as regras acima, com testes automáticos usando pastas temporárias.
**Pronto quando:** os testes cobrem conflito de nome, pasta dentro dela mesma, mudança de maiúsculas, arquivo tocando e desfazer.

### Fase 4: celular
Layout de celular, permissão, pasta Music, segundo plano e notificação. Testar em aparelho real por USB.
**Pronto quando:** toca com a tela apagada, os controles da notificação funcionam e renomear funciona em arquivos copiados pelo computador.

### Fase 5: entrega
- APK assinado para instalar no celular. Guardar a chave de assinatura fora do repositório e com backup: sem ela, não dá para atualizar o app sem desinstalar.
- Versão Windows gerada por GitHub Actions com máquina Windows, já que não é possível gerá-la no Ubuntu. Entregar instalador ou zip.
- Testar no Windows de verdade: vídeo, renomear arquivo tocando, nomes com acento e caminhos longos.
- Ícone, nome do aplicativo e um guia de uma página para o usuário final.

## Fora do escopo por enquanto

iPhone, streaming, baixar músicas, sincronizar computador e celular, letras, equalizador, editar etiquetas do mp3 e publicar em loja.
