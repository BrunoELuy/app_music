import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../arquivos/arvore_controller.dart';
import '../arquivos/item_arquivo.dart';
import '../player/estado_player.dart';
import '../player/player_controller.dart';
import 'avisos.dart';
import 'dica.dart';
import 'menu.dart';

const _alturaFaixa = 48.0;

class Fila extends ConsumerStatefulWidget {
  const Fila({super.key});

  @override
  ConsumerState<Fila> createState() => _FilaState();
}

class _FilaState extends ConsumerState<Fila> {
  final _rolagem = ScrollController();

  @override
  void initState() {
    super.initState();
    // Ao reabrir o aplicativo, a faixa atual pode estar no meio da fila.
    _mostrarAtual();
  }

  @override
  void dispose() {
    _rolagem.dispose();
    super.dispose();
  }

  /// Rola só se a faixa atual estiver fora da parte visível.
  void _mostrarAtual() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_rolagem.hasClients) return;
      final indice = ref.read(playerProvider).indiceAtual;
      if (indice < 0) return;
      final posicao = _rolagem.position;
      final topo = indice * _alturaFaixa;
      final visivel =
          topo >= posicao.pixels &&
          topo + _alturaFaixa <= posicao.pixels + posicao.viewportDimension;
      if (visivel) return;
      _rolagem.jumpTo(topo.clamp(0.0, posicao.maxScrollExtent));
    });
  }

  void _limpar() {
    final desfazer = ref.read(playerProvider.notifier).limpar();
    mostrarAviso(
      ScaffoldMessenger.of(context),
      'A fila foi esvaziada. Os arquivos continuam na pasta.',
      acao: SnackBarAction(label: 'Desfazer', onPressed: desfazer),
    );
  }

  Future<void> _irParaLocal(ItemArquivo item) async {
    final mensagens = ScaffoldMessenger.of(context);
    final arvore = ref.read(arvoreProvider.notifier);
    switch (await arvore.localizar(item.caminho)) {
      case ResultadoLocalizar.achou || ResultadoLocalizar.cancelado:
        return;
      case ResultadoLocalizar.sumiu:
        mostrarAviso(
          mensagens,
          '"${item.nome}" não está mais nessa pasta. '
          'Ela pode ter mudado de nome ou de lugar.',
        );
      case ResultadoLocalizar.outraPasta:
        final pasta = p.dirname(item.caminho);
        mostrarAviso(
          mensagens,
          'Esta música está em outra pasta: ${p.basename(pasta)}',
          acao: SnackBarAction(
            label: 'Abrir essa pasta',
            onPressed: () async {
              await arvore.abrirRaiz(pasta);
              await arvore.localizar(item.caminho);
            },
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final player = ref.read(playerProvider.notifier);
    final cores = Theme.of(context).colorScheme;
    final (fila, idAtual, tocando) = ref.watch(
      playerProvider.select((e) => (e.fila, e.idAtual, e.tocando)),
    );
    ref.listen(
      playerProvider.select((e) => e.idAtual),
      (_, _) => _mostrarAtual(),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 8, 0),
          child: SizedBox(
            height: 44,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    fila.isEmpty ? 'Fila' : 'Fila (${fila.length})',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (fila.isNotEmpty)
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: TextButton.icon(
                        onPressed: _limpar,
                        icon: const Icon(Icons.clear_all, size: 22),
                        label: const Text('Limpar fila'),
                        style: TextButton.styleFrom(
                          textStyle: const TextStyle(fontSize: 16),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Expanded(
          child: fila.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    'Clique em uma música para tocar.',
                    style: TextStyle(
                      fontSize: 16,
                      color: cores.onSurfaceVariant,
                    ),
                  ),
                )
              : ReorderableListView.builder(
                  scrollController: _rolagem,
                  buildDefaultDragHandles: false,
                  itemExtent: _alturaFaixa,
                  itemCount: fila.length,
                  onReorder: (de, para) =>
                      player.mover(fila[de].id, para > de ? para - 1 : para),
                  itemBuilder: (context, i) {
                    final faixa = fila[i];
                    return ReorderableDragStartListener(
                      key: ValueKey(faixa.id),
                      index: i,
                      child: _LinhaDaFila(
                        faixa: faixa,
                        atual: faixa.id == idAtual,
                        tocando: tocando,
                        aoClicar: () => player.tocarFaixa(faixa.id),
                        aoRemover: () => player.remover(faixa.id),
                        opcoes: () => [
                          OpcaoMenu(
                            Icons.my_location,
                            'Ir para o local',
                            () => _irParaLocal(faixa.item),
                          ),
                          OpcaoMenu(
                            Icons.vertical_align_top,
                            'Mover para o início',
                            i == 0
                                ? null
                                : () => player.moverParaInicio(faixa.id),
                          ),
                          OpcaoMenu(
                            Icons.vertical_align_bottom,
                            'Mover para o final',
                            i == fila.length - 1
                                ? null
                                : () => player.moverParaFinal(faixa.id),
                          ),
                          OpcaoMenu(
                            Icons.close,
                            'Remover da fila',
                            () => player.remover(faixa.id),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _LinhaDaFila extends StatelessWidget {
  const _LinhaDaFila({
    required this.faixa,
    required this.atual,
    required this.tocando,
    required this.aoClicar,
    required this.aoRemover,
    required this.opcoes,
  });

  final FaixaFila faixa;
  final bool atual;
  final bool tocando;
  final VoidCallback aoClicar;
  final VoidCallback aoRemover;
  final List<OpcaoMenu> Function() opcoes;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final (icone, corIcone) = switch (faixa) {
      FaixaFila(falhou: true) => (Icons.error_outline, cores.error),
      _ when atual => (
        tocando ? Icons.volume_up : Icons.pause,
        cores.onPrimaryContainer,
      ),
      FaixaFila(item: ItemArquivo(tipo: TipoItem.video)) => (
        Icons.movie_outlined,
        cores.tertiary,
      ),
      _ => (Icons.music_note, cores.primary),
    };
    return Semantics(
      selected: atual,
      child: Material(
        color: atual ? cores.primaryContainer : Colors.transparent,
        child: InkWell(
          onTap: aoClicar,
          onSecondaryTapUp: (toque) =>
              abrirMenu(context, toque.globalPosition, opcoes()),
          child: Padding(
            padding: const EdgeInsets.only(left: 16, right: 4),
            child: Row(
              children: [
                Icon(icone, size: 22, color: corIcone),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Dica(
                        texto: faixa.nome,
                        soSeCortado: true,
                        child: Text(
                          faixa.nome,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: atual ? FontWeight.w600 : null,
                            color: atual ? cores.onPrimaryContainer : null,
                          ),
                        ),
                      ),
                      if (faixa.falhou)
                        Text(
                          'Não foi possível tocar',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 13, color: cores.error),
                        ),
                    ],
                  ),
                ),
                Dica(
                  texto: 'Remover da fila',
                  child: IconButton(
                    iconSize: 22,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: 36,
                      height: 36,
                    ),
                    icon: const Icon(Icons.close),
                    onPressed: aoRemover,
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
