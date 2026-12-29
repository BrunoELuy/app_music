import 'package:app_music/player/player_controller.dart';
import 'package:app_music/player/segundo_plano.dart';
import 'package:app_music/player/som_do_aparelho.dart';
import 'package:app_music/preferencias/preferencias.dart';
import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'motor_falso.dart';
import 'som_falso.dart';

void main() {
  late MotorFalso motor;
  late SomFalso som;
  late SegundoPlano segundoPlano;

  setUp(() {
    motor = MotorFalso();
    som = SomFalso();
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
        somDoAparelhoProvider.overrideWithValue(som),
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
    expect(som.pedidos, 0);
  });

  test('tocar mostra a notificação com nome e duração', () async {
    await criar();
    await segundoPlano.play();
    await pumpEventQueue();
    expect(motor.tocando, isTrue);
    expect(som.pedidos, 1);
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

  test('uma ligação pausa, e a música volta depois', () async {
    await criar();
    await segundoPlano.play();
    som.interrupcao.add(Interrupcao.comecou);
    await pumpEventQueue();
    expect(motor.tocando, isFalse);

    som.interrupcao.add(Interrupcao.terminou);
    await pumpEventQueue();
    expect(motor.tocando, isTrue);
  });

  test('uma ligação não faz tocar o que estava em pausa', () async {
    await criar();
    await segundoPlano.play();
    await segundoPlano.pause();
    som.interrupcao
      ..add(Interrupcao.comecou)
      ..add(Interrupcao.terminou);
    await pumpEventQueue();
    expect(motor.tocando, isFalse);
  });

  test('pausar durante a ligação vale mais que o fim dela', () async {
    await criar();
    await segundoPlano.play();
    som.interrupcao.add(Interrupcao.comecou);
    await pumpEventQueue();
    await segundoPlano.pause();
    som.interrupcao.add(Interrupcao.terminou);
    await pumpEventQueue();
    expect(motor.tocando, isFalse);
  });

  test('outro aplicativo tocando pausa de vez', () async {
    await criar();
    await segundoPlano.play();
    som.interrupcao
      ..add(Interrupcao.comecouDeVez)
      ..add(Interrupcao.terminou);
    await pumpEventQueue();
    expect(motor.tocando, isFalse);
  });

  test('desconectar o fone pausa', () async {
    await criar();
    await segundoPlano.play();
    som.fone.add(null);
    await pumpEventQueue();
    expect(motor.tocando, isFalse);
  });

  test('durante uma ligação, não começa a tocar', () async {
    await criar();
    som.livre = false;
    await segundoPlano.play();
    await pumpEventQueue();
    expect(motor.tocando, isFalse);
  });

  test('tirar dos recentes só para o que está em pausa', () async {
    await criar();
    await segundoPlano.play();
    await segundoPlano.onTaskRemoved();
    expect(motor.tocando, isTrue);

    await segundoPlano.pause();
    await segundoPlano.onTaskRemoved();
    expect(estado().processingState, AudioProcessingState.idle);
    expect(som.soltos, 1);
  });

  testWidgets('depois de muito tempo em pausa, a notificação some', (
    tester,
  ) async {
    await tester.runAsync(criar);
    await segundoPlano.play();
    await tester.pump(const Duration(seconds: 1));
    await segundoPlano.pause();
    await tester.pump(tempoParaDesligar - const Duration(seconds: 5));
    expect(estado().processingState, AudioProcessingState.ready);
    await tester.pump(const Duration(seconds: 10));
    expect(estado().processingState, AudioProcessingState.idle);

    // A fila continua lá, e tocar traz a notificação de volta.
    await segundoPlano.play();
    await tester.pump(const Duration(seconds: 1));
    expect(estado().processingState, AudioProcessingState.ready);
    expect(motor.arquivo, '/m/a.mp3');
  });
}
