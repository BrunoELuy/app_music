import 'package:flutter/material.dart';

/// Dois painéis lado a lado com um separador vertical arrastável.
class PainelDividido extends StatefulWidget {
  const PainelDividido({
    super.key,
    required this.esquerda,
    required this.direita,
  });

  static const larguraMinima = 260.0;
  static const larguraSeparador = 9.0;

  final Widget esquerda;
  final Widget direita;

  @override
  State<PainelDividido> createState() => _PainelDivididoState();
}

class _PainelDivididoState extends State<PainelDividido> {
  double _posicao = 0.4;

  /// Onde o mouse deixaria o separador se não houvesse limites. Assim ele só
  /// volta a andar quando o mouse retorna até ele.
  double _larguraPedida = 0;

  double _larguraEsquerda(double util) {
    const minima = PainelDividido.larguraMinima;
    // Numa janela estreita demais para os dois mínimos, divide ao meio.
    if (util < minima * 2) return util / 2;
    return (util * _posicao).clamp(minima, util - minima);
  }

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, limites) {
        final util = (limites.maxWidth - PainelDividido.larguraSeparador).clamp(
          0.0,
          double.infinity,
        );
        final larguraEsquerda = _larguraEsquerda(util);
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(width: larguraEsquerda, child: widget.esquerda),
            MouseRegion(
              cursor: SystemMouseCursors.resizeLeftRight,
              child: GestureDetector(
                key: const Key('separador'),
                behavior: HitTestBehavior.opaque,
                onHorizontalDragStart: (_) => setState(() {
                  _larguraPedida = larguraEsquerda;
                }),
                onHorizontalDragUpdate: (detalhes) => setState(() {
                  _larguraPedida += detalhes.delta.dx;
                  if (util > 0) {
                    _posicao = (_larguraPedida / util).clamp(0.0, 1.0);
                    _posicao = _larguraEsquerda(util) / util;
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
