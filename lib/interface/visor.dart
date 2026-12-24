import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../player/motor.dart';
import '../player/motor_media_kit.dart';
import '../player/player_controller.dart';

/// Monta o quadro com a imagem do arquivo aberto, inteira e sem distorcer.
final imagemProvider = Provider<Widget Function({required bool video})>((ref) {
  final motor = ref.watch(motorProvider) as MotorMediaKit;
  return ({required video}) => Video(
    controller: motor.video,
    controls: NoVideoControls,
    // Só o vídeo precisa impedir a tela de apagar.
    wakelock: video,
    key: ValueKey(video),
    fill: video ? Colors.black : Colors.transparent,
    pauseUponEnteringBackgroundMode: false,
  );
});

/// Mostra o vídeo, a capa ou, se não houver imagem, um ícone.
class Visor extends ConsumerWidget {
  const Visor({super.key, this.aoClicarDuasVezes});

  /// Chamado só quando há um vídeo.
  final VoidCallback? aoClicarDuasVezes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cores = Theme.of(context).colorScheme;
    final montar = ref.watch(imagemProvider);
    return ValueListenableBuilder(
      valueListenable: ref.watch(motorProvider).imagem,
      builder: (context, imagem, _) => switch (imagem) {
        TipoImagem.nenhuma => Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Icon(Icons.music_note, size: 96, color: cores.outline),
          ),
        ),
        TipoImagem.capa => montar(video: false),
        TipoImagem.video => GestureDetector(
          onDoubleTap: aoClicarDuasVezes,
          child: montar(video: true),
        ),
      },
    );
  }
}
