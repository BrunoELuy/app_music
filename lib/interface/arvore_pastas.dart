import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../arquivos/aparelho.dart';
import '../arquivos/arvore_controller.dart';
import '../arquivos/caminhos.dart';
import '../arquivos/estado_arvore.dart';
import '../arquivos/item_arquivo.dart';
import '../arquivos/nomes.dart';
import '../pesquisa/pesquisa_controller.dart';
import '../player/player_controller.dart';
import 'aparecer_depois.dart';
import 'avisos.dart';
import 'celular/dialogo_nome.dart';
import 'linhas_arvore.dart';
import 'menu.dart';
import 'opcoes_musica.dart';
import 'organizar.dart';
import 'textos.dart';

const _margemLista = 8.0;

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
  final _chaveLista = GlobalKey();
  late final bool _toque = ref.read(toqueProvider);
  late final double _alturaLinha = _toque ? 56 : 40;
  late final double _recuoMaximo = _toque ? 16 : 24;

  /// Caminho do item que está sendo renomeado.
  String? _renomeando;

  // Arrastar: pasta onde o item cairia, onde está o mouse, a pasta fechada que
  // vai se abrir se ele parar em cima dela e a rolagem perto das bordas.
  String? _destino;
  DragTargetDetails<ItemArquivo>? _arraste;
  Offset? _inicio;
  String? _pastaParada;
  Timer? _abrirParada;
  Timer? _rolar;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_aoTeclar);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_aoTeclar);
    _abrirParada?.cancel();
    _rolar?.cancel();
    _rolagem.dispose();
    super.dispose();
  }

  /// Se o item destacado não aparece, leva-o para o meio da tela.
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
      final topo = _margemLista + indice * _alturaLinha;
      final visivel =
          topo >= posicao.pixels &&
          topo + _alturaLinha <= posicao.pixels + posicao.viewportDimension;
      if (visivel) return;
      final meio = topo + _alturaLinha / 2 - posicao.viewportDimension / 2;
      _rolagem.animateTo(
        meio.clamp(0.0, posicao.maxScrollExtent),
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  // Renomear

  /// O F2 vale na tela toda, não só com o foco na árvore.
  bool _aoTeclar(KeyEvent tecla) {
    if (tecla is! KeyDownEvent ||
        tecla.logicalKey != LogicalKeyboardKey.f2 ||
        // A pesquisa está na frente da árvore.
        ref.read(pesquisaProvider).ativa ||
        !(ModalRoute.isCurrentOf(context) ?? true)) {
      return false;
    }
    final estado = ref.read(arvoreProvider);
    for (final linha in estado.linhas) {
      if (linha is LinhaItem &&
          !linha.principal &&
          linha.item.caminho == estado.selecionado) {
        _comecarARenomear(linha.item);
        return true;
      }
    }
    return false;
  }

  Future<void> _comecarARenomear(ItemArquivo item) async {
    ref.read(arvoreProvider.notifier).selecionar(item.caminho);
    if (_toque) {
      final nome = await perguntarNome(context, item);
      if (nome != null && mounted) await renomearItem(context, ref, item, nome);
      return;
    }
    setState(() => _renomeando = item.caminho);
    _rolarAte(Destaque(item.caminho));
  }

  void _pararDeRenomear() => setState(() => _renomeando = null);

  bool _confirmarNome(ItemArquivo item, String nome) {
    final (antes, extensao) = separarExtensao(item.nome, ehPasta: item.ehPasta);
    if (nome != antes) {
      final problema = problemaNoNome(nome, extensao: extensao);
      if (problema != null) {
        mostrarAviso(
          ScaffoldMessenger.of(context),
          textoProblemaNome(problema),
        );
        return false;
      }
      renomearItem(context, ref, item, '$nome$extensao');
    }
    _pararDeRenomear();
    return true;
  }

  // Arrastar

  void _aoArrastar(DragTargetDetails<ItemArquivo> arraste) {
    _arraste = arraste;
    final linhas = ref.read(arvoreProvider).linhas;
    final lista = _chaveLista.currentContext!.findRenderObject()! as RenderBox;
    final y = lista.globalToLocal(arraste.offset).dy;
    final indice = ((y + _rolagem.offset - _margemLista) / _alturaLinha)
        .floor();

    final item = arraste.data;
    final pasta = _pastaDaLinha(linhas, indice);
    final serve =
        pasta != null &&
        !p.equals(pasta, p.dirname(item.caminho)) &&
        !(item.ehPasta && estaEm(item.caminho, pasta));
    if ((serve ? pasta : null) != _destino) {
      setState(() => _destino = serve ? pasta : null);
    }

    final linha = indice >= 0 && indice < linhas.length ? linhas[indice] : null;
    _abrirSeParar(
      linha is LinhaItem && linha.item.ehPasta && !linha.aberta && serve
          ? pasta
          : null,
    );
    // Segurar o dedo num item perto da borda ainda não é arrastar.
    final inicio = _inicio ??= arraste.offset;
    if (_rolar != null || (arraste.offset - inicio).distance > 20) {
      _rolarNaBorda(y, lista.size.height);
    }
  }

  /// A pasta que recebe o que for solto na linha [indice]: ela mesma, se for
  /// uma pasta, ou a pasta onde a linha está. Fora das linhas, a principal, se
  /// for uma só.
  String? _pastaDaLinha(List<LinhaArvore> linhas, int indice) {
    final raiz = ref.read(arvoreProvider).raiz;
    if (indice < 0 || indice >= linhas.length) return raiz;
    final linha = linhas[indice];
    if (linha case LinhaItem(:final item) when item.ehPasta) {
      return item.caminho;
    }
    for (var i = indice - 1; i >= 0; i--) {
      if (linhas[i] case LinhaItem(
        :final item,
        :final profundidade,
      ) when item.ehPasta && profundidade == linha.profundidade - 1) {
        return item.caminho;
      }
    }
    return raiz;
  }

  void _abrirSeParar(String? pasta) {
    if (pasta == _pastaParada) return;
    _pastaParada = pasta;
    _abrirParada?.cancel();
    if (pasta == null) return;
    _abrirParada = Timer(
      const Duration(milliseconds: 700),
      () => ref.read(arvoreProvider.notifier).abrirPasta(pasta),
    );
  }

  void _rolarNaBorda(double y, double altura) {
    const borda = 36.0;
    final passo = y < borda
        ? -8.0
        : y > altura - borda
        ? 8.0
        : 0.0;
    _rolar?.cancel();
    if (passo == 0) return;
    _rolar = Timer.periodic(const Duration(milliseconds: 16), (_) {
      final posicao = _rolagem.position;
      final novo = (posicao.pixels + passo).clamp(0.0, posicao.maxScrollExtent);
      if (novo == posicao.pixels) return;
      _rolagem.jumpTo(novo);
      // As linhas andaram sob o mouse parado.
      if (_arraste case final arraste?) _aoArrastar(arraste);
    });
  }

  void _soltarArraste() {
    _arraste = null;
    _inicio = null;
    _abrirSeParar(null);
    _rolar?.cancel();
    _rolar = null;
    if (mounted && _destino != null) setState(() => _destino = null);
  }

  void _aoSoltar(DragTargetDetails<ItemArquivo> arraste) {
    _aoArrastar(arraste);
    final destino = _destino;
    _soltarArraste();
    if (destino != null) moverItem(context, ref, arraste.data, destino);
  }

  // Menus e cliques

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

  List<OpcaoMenu> _opcoes(ItemArquivo item, {required bool principal}) {
    final player = ref.read(playerProvider.notifier);
    final mudar = [
      if (!principal) ...[
        OpcaoMenu(
          Icons.drive_file_rename_outline,
          'Renomear',
          () => _comecarARenomear(item),
        ),
        OpcaoMenu(
          Icons.drive_file_move_outline,
          'Mover para...',
          () => escolherOndeMover(context, ref, item),
        ),
      ],
    ];
    if (item.ehPasta) {
      return [
        OpcaoMenu(
          Icons.playlist_add,
          'Adicionar tudo à fila',
          () => _adicionarPasta(item),
        ),
        ...mudar,
      ];
    }
    return [...opcoesDeTocar(player, item), ...mudar];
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

    // A pesquisa cobre a árvore, com o nome que estava sendo escrito.
    ref.listen(pesquisaProvider.select((e) => e.ativa), (_, ativa) {
      if (ativa && _renomeando != null) _pararDeRenomear();
    });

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
            child: DragTarget<ItemArquivo>(
              key: _chaveLista,
              onMove: _aoArrastar,
              onLeave: (_) => _soltarArraste(),
              onAcceptWithDetails: _aoSoltar,
              builder: (context, _, _) => DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  border: _destino != null && _destino == estado.raiz
                      ? Border.all(
                          color: Theme.of(context).colorScheme.primary,
                          width: 2,
                        )
                      : null,
                ),
                child: ListView.builder(
                  controller: _rolagem,
                  padding: const EdgeInsets.symmetric(vertical: _margemLista),
                  itemExtent: _alturaLinha,
                  itemCount: linhas.length,
                  itemBuilder: (context, i) => _montarLinha(
                    linhas[i],
                    recuo,
                    selecionado: estado.selecionado,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _montarLinha(
    LinhaArvore linha,
    double recuo, {
    required String? selecionado,
  }) {
    final recuoLinha = recuo * linha.profundidade;
    return CustomPaint(
      painter: LinhasGuia(
        niveis: linha.profundidade,
        recuo: recuo,
        cor: Theme.of(context).colorScheme.outlineVariant,
      ),
      child: switch (linha) {
        LinhaItem(:final item) => _Arrastavel(
          key: ValueKey(item.caminho),
          item: item,
          // Editando o nome, o mouse seleciona o texto.
          ligado: !linha.principal && item.caminho != _renomeando,
          aoSegurar: () =>
              ref.read(arvoreProvider.notifier).selecionar(item.caminho),
          aoTerminar: _soltarArraste,
          child: LinhaDeItem(
            linha: linha,
            recuo: recuoLinha,
            selecionada: item.caminho == selecionado,
            destinoDoArraste: item.caminho == _destino,
            aoClicar: () => _clicar(item),
            opcoes: () => _opcoes(item, principal: linha.principal),
            toque: _toque,
            edicao: item.caminho == _renomeando
                ? CampoNome(
                    item: item,
                    aoConfirmar: (nome) => _confirmarNome(item, nome),
                    aoCancelar: _pararDeRenomear,
                  )
                : null,
          ),
        ),
        LinhaPastaVazia() => LinhaDeAviso(
          texto: 'Nenhuma música aqui',
          recuo: recuoLinha,
        ),
        LinhaFalha(:final motivo) => LinhaDeAviso(
          texto: textoFalhaNaLinha(motivo),
          recuo: recuoLinha,
          falha: true,
        ),
      },
    );
  }
}

/// O mouse arrasta direto. O dedo precisa segurar antes, porque o movimento
/// direto rola a lista.
class _Arrastavel extends StatelessWidget {
  const _Arrastavel({
    super.key,
    required this.item,
    required this.ligado,
    required this.aoSegurar,
    required this.aoTerminar,
    required this.child,
  });

  final ItemArquivo item;
  final bool ligado;

  /// O dedo ficou parado em cima do item.
  final VoidCallback aoSegurar;
  final VoidCallback aoTerminar;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final maximo = ligado ? 1 : 0;
    return _ComMouse(
      data: item,
      maxSimultaneousDrags: maximo,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      feedback: _EtiquetaArraste(item),
      onDragEnd: (_) => aoTerminar(),
      child: _ComDedo(
        data: item,
        maxSimultaneousDrags: maximo,
        dragAnchorStrategy: pointerDragAnchorStrategy,
        // Acima do dedo, que esconderia o nome.
        feedback: FractionalTranslation(
          translation: const Offset(-0.3, -1.6),
          child: _EtiquetaArraste(item),
        ),
        onDragStarted: aoSegurar,
        onDragEnd: (_) => aoTerminar(),
        child: child,
      ),
    );
  }
}

class _ComMouse extends Draggable<ItemArquivo> {
  const _ComMouse({
    required super.data,
    required super.maxSimultaneousDrags,
    required super.dragAnchorStrategy,
    required super.feedback,
    required super.onDragEnd,
    required super.child,
  });

  @override
  MultiDragGestureRecognizer createRecognizer(
    GestureMultiDragStartCallback onStart,
  ) => ImmediateMultiDragGestureRecognizer(
    supportedDevices: const {PointerDeviceKind.mouse},
  )..onStart = onStart;
}

class _ComDedo extends LongPressDraggable<ItemArquivo> {
  const _ComDedo({
    required super.data,
    required super.maxSimultaneousDrags,
    required super.dragAnchorStrategy,
    required super.feedback,
    required super.onDragStarted,
    required super.onDragEnd,
    required super.child,
  });

  @override
  DelayedMultiDragGestureRecognizer createRecognizer(
    GestureMultiDragStartCallback onStart,
  ) => super.createRecognizer(onStart)
    ..supportedDevices = const {
      PointerDeviceKind.touch,
      PointerDeviceKind.stylus,
      PointerDeviceKind.invertedStylus,
    };
}

/// O nome que acompanha o mouse ou o dedo.
class _EtiquetaArraste extends StatelessWidget {
  const _EtiquetaArraste(this.item);

  final ItemArquivo item;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 14, top: 10),
      child: Material(
        elevation: 6,
        borderRadius: BorderRadius.circular(6),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Text(
              item.nome,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ),
      ),
    );
  }
}
