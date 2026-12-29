import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../arquivos/estado_arvore.dart';
import '../arquivos/item_arquivo.dart';
import '../arquivos/nomes.dart';
import 'aparecer_depois.dart';
import 'dica.dart';
import 'menu.dart';

class LinhaDeItem extends StatelessWidget {
  const LinhaDeItem({
    super.key,
    required this.linha,
    required this.recuo,
    required this.selecionada,
    required this.aoClicar,
    required this.opcoes,
    this.destinoDoArraste = false,
    this.edicao,
    this.toque = false,
  });

  final LinhaItem linha;
  final double recuo;
  final bool selecionada;
  final VoidCallback aoClicar;
  final List<OpcaoMenu> Function() opcoes;

  /// O que está sendo arrastado cairia nesta pasta.
  final bool destinoDoArraste;

  /// Campo que fica no lugar do nome enquanto a pessoa renomeia.
  final Widget? edicao;

  /// Com botões do tamanho do dedo.
  final bool toque;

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
        decoration: BoxDecoration(
          color: destinoDoArraste
              ? cores.primaryContainer
              : selecionada
              ? cores.secondaryContainer
              : null,
          border: destinoDoArraste
              ? Border.all(color: cores.primary, width: 2)
              : null,
        ),
        child: InkWell(
          onTap: edicao == null ? aoClicar : null,
          onSecondaryTapUp: edicao == null
              ? (toque) => abrirMenu(context, toque.globalPosition, opcoes())
              : null,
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
                  child:
                      edicao ??
                      Dica(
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
                if (edicao == null)
                  BotaoMenu(opcoes: opcoes, tamanho: toque ? 48 : 36),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class LinhaDeAviso extends StatelessWidget {
  const LinhaDeAviso({
    super.key,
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

class LinhasGuia extends CustomPainter {
  const LinhasGuia({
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
  bool shouldRepaint(LinhasGuia antiga) =>
      niveis != antiga.niveis || recuo != antiga.recuo || cor != antiga.cor;
}

/// Edita o nome na própria linha. A extensão aparece ao lado, sem poder mudar.
class CampoNome extends StatefulWidget {
  const CampoNome({
    super.key,
    required this.item,
    required this.aoConfirmar,
    required this.aoCancelar,
  });

  final ItemArquivo item;

  /// Recebe o nome sem a extensão. Se devolver false, a edição continua.
  final bool Function(String nome) aoConfirmar;
  final VoidCallback aoCancelar;

  @override
  State<CampoNome> createState() => _CampoNomeState();
}

class _CampoNomeState extends State<CampoNome> {
  late final (String, String) _partes = separarExtensao(
    widget.item.nome,
    ehPasta: widget.item.ehPasta,
  );
  late final _texto = TextEditingController(text: _partes.$1)
    ..selection = TextSelection(baseOffset: 0, extentOffset: _partes.$1.length);
  final _foco = FocusNode();

  @override
  void initState() {
    super.initState();
    // Depois do quadro, porque o menu que fechou devolve o foco a outro lugar.
    WidgetsBinding.instance.addPostFrameCallback((_) => _foco.requestFocus());
  }

  @override
  void dispose() {
    _texto.dispose();
    _foco.dispose();
    super.dispose();
  }

  void _confirmar() {
    if (!widget.aoConfirmar(_texto.text)) _foco.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): widget.aoCancelar,
      },
      child: TextField(
        controller: _texto,
        focusNode: _foco,
        onEditingComplete: _confirmar,
        onTapOutside: (_) => widget.aoCancelar(),
        style: const TextStyle(fontSize: 16),
        decoration: InputDecoration(
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 6,
          ),
          border: const OutlineInputBorder(),
          suffixText: _partes.$2,
        ),
      ),
    );
  }
}
