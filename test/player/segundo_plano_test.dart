import 'package:app_music/player/player_controller.dart';
import 'package:app_music/player/segundo_plano.dart';
import 'package:app_music/preferencias/preferencias.dart';
import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'motor_falso.dart';

void main() {
  late MotorFalso motor;
  late SegundoPlano segundoPlano;

  setUp(() {
    motor = MotorFalso();
  });

  Future<ProviderContainer> criar() async {
    final c = ProviderContainer.test(
      overrides: [
        preferenciasProvider.overrideWithValue(
          PreferenciasEmMemoria()
            ..fila = ['/m/a.mp3', '/m/b.mp3']
            ..faixaAtual = 0,
        ),
        motorProvider.overrideWithValue(motor),
      ],
    );
    c.listen(playerProvider, (_, _) {});
    segundoPlano = c.read(segundoPlanoProvider)..ligar();
    await pumpEventQueue();
    return c;
  }

  PlaybackState estado() => segundoPlano.playbackState.value;

  test('com a fila em pausa ao abrir, não mostra notificação', () async {
    await criar();
    expect(estado().processingState, AudioProcessingState.idle);
  });

  test('tocar mostra a notificação com nome e duração', () async {
    await criar();
    await segundoPlano.play();
    await pumpEventQueue();
    expect(motor.tocando, isTrue);
    expect(estado().playing, isTrue);
    expect(estado().processingState, AudioProcessingState.ready);
    expect(estado().controls, contains(MediaControl.pause));
    expect(segundoPlano.mediaItem.value!.title, 'a');
    expect(segundoPlano.mediaItem.value!.duration, const Duration(minutes: 3));
  });

  test('os botões da notificação e do fone mandam no player', () async {
    final c = await criar();
    await segundoPlano.play();
    await segundoPlano.skipToNext();
    await pumpEventQueue();
    expect(motor.arquivo, '/m/b.mp3');
    expect(segundoPlano.mediaItem.value!.title, 'b');

    await segundoPlano.skipToPrevious();
    await pumpEventQueue();
    expect(motor.arquivo, '/m/a.mp3');

    await segundoPlano.seek(const Duration(seconds: 50));
    expect(motor.progresso.value.posicao, const Duration(seconds: 50));
    expect(estado().updatePosition, const Duration(seconds: 50));

    await segundoPlano.pause();
    await segundoPlano.pause();
    expect(c.read(playerProvider).tocando, isFalse);
    expect(estado().controls, contains(MediaControl.play));
  });
}
