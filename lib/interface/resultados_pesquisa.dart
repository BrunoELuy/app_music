import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../arquivos/aparelho.dart';
import '../arquivos/arvore_controller.dart';
import '../arquivos/item_arquivo.dart';
import '../pesquisa/pesquisa_controller.dart';
import '../player/player_controller.dart';
import 'aparecer_depois.dart';
import 'celular/dialogo_nome.dart';
import 'dica.dart';
import 'ir_para_local.dart';
import 'menu.dart';
import 'opcoes_musica.dart';
import 'organizar.dart';
import 'textos.dart';

/// As músicas achadas, cada uma com a pasta onde está.
class ResultadosPesquisa extends ConsumerStatefulWidget {
  const ResultadosPesquisa({super.key});

  @override
  ConsumerState<ResultadosPesquisa> createState() => _ResultadosPesquisaState();
}

class _ResultadosPesquisaState extends ConsumerState<ResultadosPesquisa> {
  final _rolagem = ScrollController();
  late final bool _toque = ref.read(toqueProvider);

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_aoTeclar);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_aoTeclar);
    _rolagem.dispose();
    super.dispose();
  }

  /// O F2 vale aqui como na árvore.
  bool _aoTeclar(KeyEvent tecla) {
    if (tecla is! KeyDownEvent ||
        tecla.logicalKey != LogicalKeyboardKey.f2 ||
        !(ModalRoute.isCurrentOf(context) ?? true)) {
      return false;
    }
    final selecionado = ref.read(arvoreProvider).selecionado;
    for (final musica in ref.read(pesquisaProvider).resultados ?? const []) {
      if (musica.caminho == selecionado) {
        _renomear(musica);
        return true;
      }
    }
    return false;
  }

  void _tocar(ItemArquivo musica) {
    ref.read(arvoreProvider.notifier).selecionar(musica.caminho);
    ref.read(playerProvider.notifier).tocarAgora(musica);
  }

  Future<void> _renomear(ItemArquivo musica) async {
    ref.read(arvoreProvider.notifier).selecionar(musica.caminho);
    final nome = await perguntarNome(context, musica);
    if (nome != null && mounted) await renomearItem(context, ref, musica, nome);
  }

  List<OpcaoMenu> _opcoes(ItemArquivo musica) => [
    ...opcoesDeTocar(ref.read(playerProvider.notifier), musica),
    OpcaoMenu(
      Icons.my_location,
      'Ir para o local',
      () => irParaLocal(context, ref, musica),
    ),
    OpcaoMenu(
      Icons.drive_file_rename_outline,
      'Renomear',
      () => _renomear(musica),
    ),
    OpcaoMenu(
      Icons.drive_file_move_outline,
      'Mover para...',
      () => escolherOndeMover(context, ref, musica),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final EstadoPesquisa(:termo, :resultados, :houveFalha) = ref.watch(
      pesquisaProvider,
    );
    final selecionado = ref.watch(arvoreProvider.select((e) => e.selecionado));
    final raizes = ref.watch(arvoreProvider.select((e) => e.raizes));

    // Outra pesquisa começa do topo.
    ref.listen(pesquisaProvider.select((e) => e.termo), (_, _) {
      if (_rolagem.hasClients) _rolagem.jumpTo(0);
    });

    if (resultados == null) {
      return const AparecerDepois(
        child: Center(
          child: Text('Procurando...', style: TextStyle(fontSize: 18)),
        ),
      );
    }

    final cores = Theme.of(context).colorScheme;
    // Duas linhas de texto, que crescem com a letra do aparelho.
    final altura =
        MediaQuery.textScalerOf(context).scale(40) + (_toque ? 22 : 10);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
          child: Semantics(
            liveRegion: true,
            child: Text(
              textoAchadas(resultados.length, termo, houveFalha: houveFalha),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 15, color: cores.onSurfaceVariant),
            ),
          ),
        ),
        Expanded(
          child: Material(
            color: cores.surface,
            child: ScrollbarTheme(
              data: const ScrollbarThemeData(
                thumbVisibility: WidgetStatePropertyAll(true),
              ),
              child: ListView.builder(
                controller: _rolagem,
                padding: const EdgeInsets.only(bottom: 8),
                itemExtent: altura,
                itemCount: resultados.length,
                itemBuilder: (_, i) {
                  final musica = resultados[i];
                  return _LinhaDeMusica(
                    key: ValueKey(musica.caminho),
                    musica: musica,
                    pasta: textoPasta(musica.caminho, raizes),
                    selecionada: musica.caminho == selecionado,
                    toque: _toque,
                    aoClicar: () => _tocar(musica),
                    opcoes: () => _opcoes(musica),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _LinhaDeMusica extends StatelessWidget {
  const _LinhaDeMusica({
    super.key,
    required this.musica,
    required this.pasta,
    required this.selecionada,
    required this.toque,
    required this.aoClicar,
    required this.opcoes,
  });

  final ItemArquivo musica;
  final String pasta;
  final bool selecionada;
  final bool toque;
  final VoidCallback aoClicar;
  final List<OpcaoMenu> Function() opcoes;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final video = musica.tipo == TipoItem.video;
    return Semantics(
      selected: selecionada,
      child: Ink(
        color: selecionada ? cores.secondaryContainer : null,
        child: InkWell(
          onTap: aoClicar,
          onSecondaryTapUp: (toque) =>
              abrirMenu(context, toque.globalPosition, opcoes()),
          child: Padding(
            padding: const EdgeInsets.only(left: 16, right: 4),
            child: Row(
              children: [
                Icon(
                  video ? Icons.movie_outlined : Icons.play_circle_outline,
                  size: 24,
                  color: video ? cores.tertiary : cores.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _texto(musica.nome, const TextStyle(fontSize: 16)),
                      _texto(
                        pasta,
                        TextStyle(fontSize: 13, color: cores.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                BotaoMenu(opcoes: opcoes, tamanho: toque ? 48 : 36),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _texto(String texto, TextStyle estilo) => Dica(
    texto: texto,
    soSeCortado: true,
    child: Text(
      texto,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: estilo,
    ),
  );
}
