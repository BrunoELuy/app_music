import 'package:flutter/material.dart';

/// Dois painéis lado a lado com um separador vertical arrastável.
class PainelDividido extends StatefulWidget {
  const PainelDividido({
    super.key,
    required this.esquerda,
    required this.direita,
  });

  static const larguraSeparador = 9.0;

  final Widget esquerda;
  final Widget direita;

  @override
  State<PainelDividido> createState() => _PainelDivididoState();
}

class _PainelDivididoState extends State<PainelDividido> {
  double _posicao = 0.4;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, limites) {
        final util = (limites.maxWidth - PainelDividido.larguraSeparador).clamp(
          0.0,
          double.infinity,
        );
        final larguraEsquerda = util * _posicao;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(width: larguraEsquerda, child: widget.esquerda),
            MouseRegion(
              cursor: SystemMouseCursors.resizeLeftRight,
              child: GestureDetector(
                key: const Key('separador'),
                behavior: HitTestBehavior.opaque,
                onHorizontalDragUpdate: (detalhes) => setState(() {
                  if (util > 0) {
                    _posicao += detalhes.delta.dx / util;
                    _posicao = _posicao.clamp(0.0, 1.0);
                  }
                }),
                child: SizedBox(
                  width: PainelDividido.larguraSeparador,
                  child: Center(
                    child: Container(width: 1, color: cores.outlineVariant),
                  ),
                ),
              ),
            ),
            Expanded(child: widget.direita),
          ],
        );
      },
    );
  }
}
