import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../arquivos/arvore_controller.dart';
import '../arquivos/estado_arvore.dart';
import '../arquivos/item_arquivo.dart';
import '../arquivos/nomes.dart';
import '../player/player_controller.dart';
import 'aparecer_depois.dart';
import 'avisos.dart';
import 'linhas_arvore.dart';
import 'menu.dart';
import 'organizar.dart';
import 'textos.dart';

const _alturaLinha = 40.0;
const _margemLista = 8.0;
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

  /// Caminho do item que está sendo renomeado.
  String? _renomeando;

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
        !(ModalRoute.isCurrentOf(context) ?? true)) {
      return false;
    }
    final estado = ref.read(arvoreProvider);
    for (final linha in estado.linhas) {
      if (linha is LinhaItem && linha.item.caminho == estado.selecionado) {
        _comecarARenomear(linha.item);
        return true;
      }
    }
    return false;
  }

  void _comecarARenomear(ItemArquivo item) {
    ref.read(arvoreProvider.notifier).selecionar(item.caminho);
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

  List<OpcaoMenu> _opcoes(ItemArquivo item) {
    final player = ref.read(playerProvider.notifier);
    final mudar = [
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
      ...mudar,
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
        LinhaItem(:final item) => LinhaDeItem(
          key: ValueKey(item.caminho),
          linha: linha,
          recuo: recuoLinha,
          selecionada: item.caminho == selecionado,
          aoClicar: () => _clicar(item),
          opcoes: () => _opcoes(item),
          edicao: item.caminho == _renomeando
              ? CampoNome(
                  item: item,
                  aoConfirmar: (nome) => _confirmarNome(item, nome),
                  aoCancelar: _pararDeRenomear,
                )
              : null,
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
