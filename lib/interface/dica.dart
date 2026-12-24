import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Texto que aparece com o mouse parado em cima de [child].
///
/// A dica do Flutter segura o mouse: em uma lista, ela cobre a linha de baixo e
/// o clique ali se perde. Esta só é vista, e o mouse passa por ela.
class Dica extends StatefulWidget {
  const Dica({
    super.key,
    required this.texto,
    this.soSeCortado = false,
    required this.child,
  });

  final String texto;

  /// Só aparece se o texto dentro de [child] não coube inteiro.
  final bool soSeCortado;
  final Widget child;

  @override
  State<Dica> createState() => _DicaState();
}

class _DicaState extends State<Dica> {
  final _dica = OverlayPortalController();
  Timer? _espera;

  @override
  void dispose() {
    _espera?.cancel();
    super.dispose();
  }

  void _entrar(PointerEnterEvent mouse) {
    // Com o botão apertado, a pessoa está arrastando.
    if (mouse.down || widget.texto.isEmpty) return;
    _espera?.cancel();
    _espera = Timer(const Duration(milliseconds: 600), () {
      if (widget.soSeCortado && !_cortado(context.findRenderObject()!)) return;
      _dica.show();
    });
  }

  void _sair() {
    _espera?.cancel();
    if (_dica.isShowing) _dica.hide();
  }

  bool _cortado(RenderObject objeto) {
    if (objeto is RenderParagraph) return objeto.didExceedMaxLines;
    var cortado = false;
    objeto.visitChildren((filho) => cortado = cortado || _cortado(filho));
    return cortado;
  }

  Widget _montarDica(BuildContext context) {
    final alvo = this.context.findRenderObject()! as RenderBox;
    final tela = Overlay.of(this.context).context.findRenderObject();
    final tema = Theme.of(context).tooltipTheme;
    return Positioned.fill(
      child: IgnorePointer(
        child: CustomSingleChildLayout(
          delegate: _PertoDe(
            alvo.localToGlobal(alvo.size.center(Offset.zero), ancestor: tela),
            alvo.size.height / 2,
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: tema.decoration,
            child: Text(widget.texto, style: tema.textStyle),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      tooltip: widget.soSeCortado ? null : widget.texto,
      child: MouseRegion(
        opaque: false,
        onEnter: _entrar,
        onExit: (_) => _sair(),
        child: Listener(
          onPointerDown: (_) => _sair(),
          child: OverlayPortal(
            controller: _dica,
            overlayChildBuilder: _montarDica,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// Logo abaixo do alvo ou, se não couber, acima.
class _PertoDe extends SingleChildLayoutDelegate {
  const _PertoDe(this.centro, this.meiaAltura);

  final Offset centro;
  final double meiaAltura;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints tela) => tela.loosen();

  @override
  Offset getPositionForChild(Size tela, Size dica) => positionDependentBox(
    size: tela,
    childSize: dica,
    target: centro,
    preferBelow: true,
    verticalOffset: meiaAltura + 6,
  );

  @override
  bool shouldRelayout(_PertoDe antigo) =>
      centro != antigo.centro || meiaAltura != antigo.meiaAltura;
}
