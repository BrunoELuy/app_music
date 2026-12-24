import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../player/player_controller.dart';
import 'textos.dart';

/// Barra de progresso.
class ControlesPlayer extends StatelessWidget {
  const ControlesPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [const _BarraProgresso()],
    );
  }
}

class _BarraProgresso extends ConsumerStatefulWidget {
  const _BarraProgresso();

  @override
  ConsumerState<_BarraProgresso> createState() => _BarraProgressoState();
}

class _BarraProgressoState extends ConsumerState<_BarraProgresso> {
  /// Onde o dedo ou o mouse está, enquanto a pessoa arrasta.
  double? _arrastando;

  @override
  Widget build(BuildContext context) {
    final temFaixa = ref.watch(playerProvider.select((e) => e.atual != null));
    return ValueListenableBuilder(
      valueListenable: ref.watch(motorProvider).progresso,
      builder: (context, progresso, _) {
        final total = progresso.duracao.inMilliseconds.toDouble();
        final agora = math.min(
          _arrastando ?? progresso.posicao.inMilliseconds.toDouble(),
          total,
        );
        final posicao = Duration(milliseconds: agora.round());
        const estilo = TextStyle(
          fontSize: 15,
          fontFeatures: [FontFeature.tabularFigures()],
        );
        return Row(
          children: [
            Text(textoTempo(posicao), style: estilo),
            Expanded(
              child: Semantics(
                label: 'Posição na música',
                child: Slider(
                  key: const Key('progresso'),
                  max: math.max(total, 1),
                  value: agora,
                  semanticFormatterCallback: (_) => textoTempo(posicao),
                  onChanged: temFaixa && total > 0
                      ? (valor) => setState(() => _arrastando = valor)
                      : null,
                  onChangeEnd: (valor) {
                    ref
                        .read(playerProvider.notifier)
                        .irPara(Duration(milliseconds: valor.round()));
                    setState(() => _arrastando = null);
                  },
                ),
              ),
            ),
            Text(textoTempo(progresso.duracao), style: estilo),
          ],
        );
      },
    );
  }
}
