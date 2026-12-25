import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../arquivos/aparelho.dart';
import '../player/motor.dart';
import '../player/player_controller.dart';
import 'textos.dart';

/// Barra de progresso, botões e volume.
class ControlesPlayer extends ConsumerWidget {
  const ControlesPlayer({super.key, required this.botaoTelaCheia});

  /// Aparece só quando o arquivo aberto é um vídeo.
  final Widget botaoTelaCheia;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const _BarraProgresso(),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 16,
          children: [
            const FittedBox(fit: BoxFit.scaleDown, child: _Botoes()),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const _Volume(),
                  ValueListenableBuilder(
                    valueListenable: ref.watch(motorProvider).imagem,
                    builder: (context, imagem, _) => imagem == TipoImagem.video
                        ? botaoTelaCheia
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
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

class _Botoes extends ConsumerWidget {
  const _Botoes();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.read(playerProvider.notifier);
    final (temFaixa, temProxima, temFila, tocando) = ref.watch(
      playerProvider.select(
        (e) =>
            (e.atual != null, e.proxima != null, e.fila.isNotEmpty, e.tocando),
      ),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Reiniciar a música',
          iconSize: 28,
          icon: const Icon(Icons.replay),
          onPressed: temFaixa ? player.reiniciar : null,
        ),
        IconButton(
          tooltip: 'Anterior',
          iconSize: 36,
          icon: const Icon(Icons.skip_previous),
          onPressed: temFaixa ? player.anterior : null,
        ),
        IconButton.filled(
          tooltip: tocando ? 'Pausar' : 'Tocar',
          iconSize: 40,
          icon: Icon(tocando ? Icons.pause : Icons.play_arrow),
          onPressed: temFila ? player.alternar : null,
        ),
        IconButton(
          tooltip: 'Próxima',
          iconSize: 36,
          icon: const Icon(Icons.skip_next),
          onPressed: temProxima ? player.proxima : null,
        ),
      ],
    );
  }
}

class _Volume extends ConsumerWidget {
  const _Volume();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.read(playerProvider.notifier);
    final (volume, mudo) = ref.watch(
      playerProvider.select((e) => (e.volume, e.mudo)),
    );
    final semSom = mudo || volume == 0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: mudo ? 'Ligar o som' : 'Mudo',
          iconSize: 28,
          icon: Icon(
            semSom
                ? Icons.volume_off
                : volume < 50
                ? Icons.volume_down
                : Icons.volume_up,
          ),
          onPressed: player.alternarMudo,
        ),
        // No celular, o volume é o dos botões do aparelho.
        if (!ref.watch(toqueProvider))
          SizedBox(
            width: 140,
            child: Semantics(
              label: 'Volume',
              child: Slider(
                key: const Key('volume'),
                max: 100,
                value: mudo ? 0 : volume,
                onChanged: player.definirVolume,
                onChangeEnd: (_) => player.gravarVolume(),
              ),
            ),
          ),
      ],
    );
  }
}
