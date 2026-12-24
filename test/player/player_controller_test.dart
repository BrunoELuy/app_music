import 'dart:async';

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
  List<String> nomes() => [for (final f in estado().fila) f.nome];
  int id(String nome) => estado().fila.firstWhere((f) => f.nome == nome).id;

  /// Fila com as faixas de [texto], tocando a de nome [atual].
  Future<void> filaCom(String texto, {required String atual}) async {
    player().adicionar([for (final nome in texto.split('')) musica(nome)]);
    await player().tocarFaixa(id(atual));
    await pumpEventQueue();
  }

  group('entrar na fila', () {
    test('clicar toca logo depois da faixa atual, sem limpar a fila', () async {
      await filaCom('abc', atual: 'b');
      await player().tocarAgora(musica('x'));
      expect(nomes(), ['a', 'b', 'x', 'c']);
      expect(estado().atual?.nome, 'x');
      expect(motor.arquivo, '/m/x.mp3');
      expect(motor.tocando, isTrue);
    });

    test('clique duplo não coloca a música duas vezes', () async {
      unawaited(player().tocarAgora(musica('a')));
      await player().tocarAgora(musica('a'));
      await pumpEventQueue();
      expect(nomes(), ['a']);
      expect(motor.abertos, hasLength(1));
      expect(estado().tocando, isTrue);
    });

    test('tocar a seguir não interrompe a atual', () async {
      await filaCom('ab', atual: 'a');
      player().tocarASeguir(musica('x'));
      expect(nomes(), ['a', 'x', 'b']);
      expect(estado().atual?.nome, 'a');
    });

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

  group('mexer na fila', () {
    test('reordenar mantém a faixa atual', () async {
      await filaCom('abcd', atual: 'b');
      player().mover(id('b'), 3);
      expect(nomes(), ['a', 'c', 'd', 'b']);
      player().moverParaInicio(id('d'));
      expect(nomes(), ['d', 'a', 'c', 'b']);
      player().moverParaFinal(id('a'));
      expect(nomes(), ['d', 'c', 'b', 'a']);
      expect(estado().atual?.nome, 'b');
      expect(motor.tocando, isTrue);
    });
  });

  group('controles', () {
    test('no fim da faixa vai para a próxima; no fim da fila, para', () async {
      await filaCom('ab', atual: 'a');
      motor.chegarAoFim();
      await pumpEventQueue();
      expect(estado().atual?.nome, 'b');
      expect(estado().tocando, isTrue);

      motor.chegarAoFim();
      await pumpEventQueue();
      expect(estado().atual?.nome, 'b');
      expect(estado().tocando, isFalse);
    });

    test('tocar depois do fim recomeça a última', () async {
      await filaCom('a', atual: 'a');
      motor.posicaoEm(180);
      motor.chegarAoFim();
      await player().alternar();
      expect(motor.tocando, isTrue);
      expect(motor.progresso.value.posicao, Duration.zero);
    });

    test('tocar depois do fim segue para o que entrou na fila', () async {
      await filaCom('a', atual: 'a');
      motor.chegarAoFim();
      player().adicionar([musica('b')]);
      await player().alternar();
      expect(estado().atual?.nome, 'b');
    });

    test('anterior volta ao início depois de 3 segundos', () async {
      await filaCom('ab', atual: 'b');
      motor.posicaoEm(4);
      await player().anterior();
      expect(estado().atual?.nome, 'b');
      expect(motor.progresso.value.posicao, Duration.zero);

      motor.posicaoEm(2);
      await player().anterior();
      expect(estado().atual?.nome, 'a');
    });

    test('reiniciar em pausa continua em pausa', () async {
      await filaCom('a', atual: 'a');
      await player().alternar();
      motor.posicaoEm(50);
      await player().reiniciar();
      expect(motor.progresso.value.posicao, Duration.zero);
      expect(motor.tocando, isFalse);
    });
  });
}
