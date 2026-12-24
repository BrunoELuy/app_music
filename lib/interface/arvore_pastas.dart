import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../arquivos/arvore_controller.dart';
import '../arquivos/estado_arvore.dart';
import '../arquivos/item_arquivo.dart';
import '../player/player_controller.dart';
import 'aparecer_depois.dart';
import 'avisos.dart';
import 'dica.dart';
import 'menu.dart';
import 'textos.dart';

const _alturaLinha = 40.0;
const _recuoMaximo = 24.0;

/// Espaço que sempre sobra para o ícone e o nome, por mais funda que seja a
/// pasta.
const _larguraReservada = 180.0;

class ArvorePastas extends ConsumerStatefulWidget {
  const ArvorePastas({super.key});

  @override
  ConsumerState<ArvorePastas> createState() => _ArvorePastasState();
}

class _ArvorePastasState extends ConsumerState<ArvorePastas> {
  final _rolagem = ScrollController();

  @override
  void dispose() {
    _rolagem.dispose();
    super.dispose();
  }

  /// Leva o item destacado para o meio da tela.
  void _rolarAte(Destaque? destaque) {
    if (destaque == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_rolagem.hasClients) return;
      final indice = ref
          .read(arvoreProvider)
          .linhas
          .indexWhere(
            (l) => l is LinhaItem && l.item.caminho == destaque.caminho,
          );
      if (indice < 0) return;
      final posicao = _rolagem.position;
      final meio =
          (indice + 0.5) * _alturaLinha - posicao.viewportDimension / 2;
      _rolagem.animateTo(
        meio.clamp(0.0, posicao.maxScrollExtent),
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  void _clicar(ItemArquivo item) {
    final arvore = ref.read(arvoreProvider.notifier);
    if (item.ehPasta) {
      arvore.alternarPasta(item.caminho);
    } else {
      arvore.selecionar(item.caminho);
      ref.read(playerProvider.notifier).tocarAgora(item);
    }
  }

  Future<void> _adicionarPasta(ItemArquivo pasta) async {
    final mensagens = ScaffoldMessenger.of(context);
    final player = ref.read(playerProvider.notifier);
    final musicas = await ref
        .read(leitorPastasProvider)
        .lerMusicas(pasta.caminho);
    player.adicionar(musicas.itens);
    mostrarAviso(
      mensagens,
      textoAdicionadas(musicas.itens.length, houveFalha: musicas.houveFalha),
    );
  }

  List<OpcaoMenu> _opcoes(ItemArquivo item) {
    final player = ref.read(playerProvider.notifier);
    if (item.ehPasta) {
      return [
        OpcaoMenu(
          Icons.playlist_add,
          'Adicionar tudo à fila',
          () => _adicionarPasta(item),
        ),
      ];
    }
    return [
      OpcaoMenu(Icons.play_arrow, 'Tocar agora', () => player.tocarAgora(item)),
      OpcaoMenu(
        Icons.playlist_play,
        'Tocar a seguir',
        () => player.tocarASeguir(item),
      ),
      OpcaoMenu(
        Icons.playlist_add,
        'Adicionar à fila',
        () => player.adicionar([item]),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final estado = ref.watch(arvoreProvider);
    final linhas = estado.linhas;

    // Outra pasta principal começa do topo.
    ref.listen(arvoreProvider.select((e) => e.raiz), (_, _) {
      if (_rolagem.hasClients) _rolagem.jumpTo(0);
    });

    ref.listen(
      arvoreProvider.select((e) => e.destaque),
      (_, destaque) => _rolarAte(destaque),
    );

    if (estado.situacao == SituacaoRaiz.carregando) {
      return const AparecerDepois(
        child: Center(
          child: Text('Abrindo a pasta...', style: TextStyle(fontSize: 18)),
        ),
      );
    }

    final maisFunda = linhas.fold(0, (m, l) => math.max(m, l.profundidade));

    return LayoutBuilder(
      builder: (context, limites) {
        final livre = math.max(0.0, limites.maxWidth - _larguraReservada);
        final recuo = maisFunda == 0
            ? _recuoMaximo
            : math.min(_recuoMaximo, livre / maisFunda);
        return Material(
          color: Theme.of(context).colorScheme.surface,
          child: ScrollbarTheme(
            data: const ScrollbarThemeData(
              thumbVisibility: WidgetStatePropertyAll(true),
            ),
            child: ListView.builder(
              controller: _rolagem,
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemExtent: _alturaLinha,
              itemCount: linhas.length,
              itemBuilder: (context, i) {
                final linha = linhas[i];
                return CustomPaint(
                  painter: _LinhasGuia(
                    niveis: linha.profundidade,
                    recuo: recuo,
                    cor: Theme.of(context).colorScheme.outlineVariant,
                  ),
                  child: switch (linha) {
                    LinhaItem(:final item) => _LinhaDeItem(
                      key: ValueKey(item.caminho),
                      linha: linha,
                      recuo: recuo * linha.profundidade,
                      selecionada: item.caminho == estado.selecionado,
                      aoClicar: () => _clicar(item),
                      opcoes: () => _opcoes(item),
                    ),
                    LinhaPastaVazia() => _LinhaDeAviso(
                      texto: 'Nenhuma música aqui',
                      recuo: recuo * linha.profundidade,
                    ),
                    LinhaFalha(:final motivo) => _LinhaDeAviso(
                      texto: textoFalhaNaLinha(motivo),
                      recuo: recuo * linha.profundidade,
                      falha: true,
                    ),
                  },
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _LinhaDeItem extends StatelessWidget {
  const _LinhaDeItem({
    super.key,
    required this.linha,
    required this.recuo,
    required this.selecionada,
    required this.aoClicar,
    required this.opcoes,
  });

  final LinhaItem linha;
  final double recuo;
  final bool selecionada;
  final VoidCallback aoClicar;
  final List<OpcaoMenu> Function() opcoes;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final item = linha.item;
    final (icone, corIcone) = switch (item.tipo) {
      TipoItem.pasta => (
        linha.aberta ? Icons.folder_open : Icons.folder,
        const Color(0xFFE0A030),
      ),
      TipoItem.musica => (Icons.play_circle_outline, cores.primary),
      TipoItem.video => (Icons.movie_outlined, cores.tertiary),
    };
    return Semantics(
      expanded: item.ehPasta ? linha.aberta : null,
      selected: selecionada,
      child: Ink(
        color: selecionada ? cores.secondaryContainer : null,
        child: InkWell(
          onTap: aoClicar,
          onSecondaryTapUp: (toque) =>
              abrirMenu(context, toque.globalPosition, opcoes()),
          child: Padding(
            padding: EdgeInsets.only(left: recuo + 4, right: 4),
            child: Row(
              children: [
                SizedBox(
                  width: 28,
                  child: item.ehPasta
                      ? Icon(linha.aberta ? Icons.remove : Icons.add, size: 20)
                      : null,
                ),
                Icon(icone, size: 24, color: corIcone),
                const SizedBox(width: 8),
                Expanded(
                  child: Dica(
                    texto: item.nome,
                    soSeCortado: true,
                    child: Text(
                      item.nome,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ),
                if (linha.lendo)
                  const AparecerDepois(
                    child: SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                BotaoMenu(opcoes: opcoes),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LinhaDeAviso extends StatelessWidget {
  const _LinhaDeAviso({
    required this.texto,
    required this.recuo,
    this.falha = false,
  });

  final String texto;
  final double recuo;
  final bool falha;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(left: recuo + 32, right: 12),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Dica(
          texto: texto,
          soSeCortado: true,
          child: Text(
            texto,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15,
              fontStyle: FontStyle.italic,
              color: falha ? cores.error : cores.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class _LinhasGuia extends CustomPainter {
  const _LinhasGuia({
    required this.niveis,
    required this.recuo,
    required this.cor,
  });

  final int niveis;
  final double recuo;
  final Color cor;

  @override
  void paint(Canvas canvas, Size size) {
    final tinta = Paint()..color = cor;
    for (var nivel = 0; nivel < niveis; nivel++) {
      // Alinhada ao centro do + da pasta daquele nível.
      final x = nivel * recuo + 18;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), tinta);
    }
  }

  @override
  bool shouldRepaint(_LinhasGuia antiga) =>
      niveis != antiga.niveis || recuo != antiga.recuo || cor != antiga.cor;
}
