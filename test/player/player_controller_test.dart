import 'package:app_music/arquivos/item_arquivo.dart';
import 'package:app_music/player/estado_player.dart';
import 'package:app_music/player/player_controller.dart';
import 'package:app_music/preferencias/preferencias.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'motor_falso.dart';

ItemArquivo musica(String nome) => ItemArquivo(
  caminho: '/m/$nome.mp3',
  nome: '$nome.mp3',
  tipo: TipoItem.musica,
);

void main() {
  late MotorFalso motor;
  late PreferenciasEmMemoria preferencias;
  late ProviderContainer container;

  setUp(() {
    motor = MotorFalso();
    preferencias = PreferenciasEmMemoria();
    container = ProviderContainer(
      overrides: [
        motorProvider.overrideWithValue(motor),
        preferenciasProvider.overrideWithValue(preferencias),
      ],
    );
    addTearDown(container.dispose);
  });

  PlayerController player() => container.read(playerProvider.notifier);
  EstadoPlayer estado() => container.read(playerProvider);
  group('entrar na fila', () {
    test('adicionar com a fila vazia prepara a primeira em pausa', () async {
      player().adicionar([musica('a'), musica('b')]);
      await pumpEventQueue();
      expect(estado().atual?.nome, 'a');
      expect(motor.arquivo, '/m/a.mp3');
      expect(motor.tocando, isFalse);
      await player().alternar();
      expect(motor.tocando, isTrue);
    });
  });
}
