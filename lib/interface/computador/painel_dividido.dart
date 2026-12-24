import 'package:flutter/material.dart';

/// Dois painéis lado a lado com um separador vertical arrastável.
class PainelDividido extends StatefulWidget {
  const PainelDividido({
    super.key,
    required this.esquerda,
    required this.direita,
    required this.aoSoltar,
    this.posicaoInicial = 0.4,
  });

  static const larguraMinima = 260.0;
  static const larguraSeparador = 9.0;

  final Widget esquerda;
  final Widget direita;

  /// Parte da largura ocupada pela esquerda, de 0 a 1.
  final double posicaoInicial;

  /// Chamado com a nova posição quando a pessoa termina de arrastar.
  final ValueChanged<double> aoSoltar;

  @override
  State<PainelDividido> createState() => _PainelDivididoState();
}

class _PainelDivididoState extends State<PainelDividido> {
  late double _posicao = widget.posicaoInicial;

  /// Onde o mouse deixaria o separador se não houvesse limites. Assim ele só
  /// volta a andar quando o mouse retorna até ele.
  double _larguraPedida = 0;
  bool _arrastando = false;
  bool _mouseEmCima = false;

  double _larguraEsquerda(double util) {
    const minima = PainelDividido.larguraMinima;
    // Numa janela estreita demais para os dois mínimos, divide ao meio.
    if (util < minima * 2) return util / 2;
    return (util * _posicao).clamp(minima, util - minima);
  }

  void _soltar() {
    setState(() => _arrastando = false);
    widget.aoSoltar(_posicao);
  }

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final destacado = _arrastando || _mouseEmCima;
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
              onEnter: (_) => setState(() => _mouseEmCima = true),
              onExit: (_) => setState(() => _mouseEmCima = false),
              child: GestureDetector(
                key: const Key('separador'),
                behavior: HitTestBehavior.opaque,
                onHorizontalDragStart: (_) => setState(() {
                  _arrastando = true;
                  _larguraPedida = larguraEsquerda;
                }),
                onHorizontalDragUpdate: (detalhes) => setState(() {
                  _larguraPedida += detalhes.delta.dx;
                  if (util > 0) {
                    _posicao = (_larguraPedida / util).clamp(0.0, 1.0);
                    _posicao = _larguraEsquerda(util) / util;
                  }
                }),
                onHorizontalDragEnd: (_) => _soltar(),
                onHorizontalDragCancel: () {
                  if (_arrastando) _soltar();
                },
                child: SizedBox(
                  width: PainelDividido.larguraSeparador,
                  child: Center(
                    child: Container(
                      width: destacado ? 4 : 1,
                      color: destacado ? cores.primary : cores.outlineVariant,
                    ),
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
