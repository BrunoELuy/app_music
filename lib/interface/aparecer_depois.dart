import 'package:flutter/material.dart';

/// Mostra [child] só depois de um instante, para um aviso de espera não piscar
/// quando a leitura é rápida.
class AparecerDepois extends StatelessWidget {
  const AparecerDepois({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 500),
      curve: const Interval(0.6, 1),
      builder: (context, opacidade, filho) =>
          Opacity(opacity: opacidade, child: filho),
      child: child,
    );
  }
}
