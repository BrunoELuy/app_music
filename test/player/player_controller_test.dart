import 'dart:async';

import 'package:app_music/arquivos/item_arquivo.dart';
import 'package:app_music/player/estado_player.dart';
import 'package:app_music/player/player_controller.dart';
import 'package:app_music/preferencias/preferencias.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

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

    test('remover outra faixa não interrompe a atual', () async {
      await filaCom('abc', atual: 'b');
      final abertos = motor.abertos.length;
      player().remover(id('a'));
      expect(nomes(), ['b', 'c']);
      expect(estado().atual?.nome, 'b');
      expect(motor.abertos, hasLength(abertos));
    });

    test('remover a atual segue para a próxima', () async {
      await filaCom('abc', atual: 'b');
      player().remover(id('b'));
      await pumpEventQueue();
      expect(estado().atual?.nome, 'c');
      expect(motor.tocando, isTrue);
    });

    test('remover a atual em pausa continua em pausa', () async {
      await filaCom('abc', atual: 'b');
      await player().alternar();
      player().remover(id('b'));
      await pumpEventQueue();
      expect(motor.arquivo, '/m/c.mp3');
      expect(motor.tocando, isFalse);
    });

    test('remover a última da fila para e solta o arquivo', () async {
      await filaCom('ab', atual: 'b');
      player().remover(id('b'));
      expect(estado().atual, isNull);
      expect(motor.arquivo, isNull);
      await player().alternar();
      expect(estado().atual?.nome, 'a');
    });

    test('limpar esvazia, para e pode ser desfeito', () async {
      await filaCom('abc', atual: 'b');
      motor.posicaoEm(70);
      final desfazer = player().limpar();
      expect(nomes(), isEmpty);
      expect(estado().atual, isNull);
      expect(motor.arquivo, isNull);
      await pumpEventQueue();
      expect(preferencias.fila, isEmpty);

      desfazer();
      await pumpEventQueue();
      expect(nomes(), ['a', 'b', 'c']);
      expect(estado().atual?.nome, 'b');
      expect(motor.tocando, isTrue);
      expect(motor.progresso.value.posicao, const Duration(seconds: 70));
    });

    test('desfazer a limpeza não interrompe o que começou depois', () async {
      await filaCom('ab', atual: 'a');
      final desfazer = player().limpar();
      await player().tocarAgora(musica('x'));
      desfazer();
      await pumpEventQueue();
      expect(nomes(), ['a', 'b', 'x']);
      expect(estado().atual?.nome, 'x');
      expect(motor.arquivo, '/m/x.mp3');
    });

    test('a mesma música pode estar duas vezes', () async {
      player().adicionar([musica('a'), musica('a')]);
      player().remover(estado().fila.last.id);
      expect(nomes(), ['a']);
      expect(estado().atual, isNotNull);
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

    test('ir para o fim para um pouco antes, para a faixa terminar', () async {
      await filaCom('a', atual: 'a');
      await player().irPara(const Duration(minutes: 3));
      expect(
        motor.progresso.value.posicao,
        const Duration(minutes: 2, seconds: 59, milliseconds: 500),
      );
    });

    test('mudo guarda o volume e mexer no volume liga o som', () {
      player().definirVolume(60);
      player().alternarMudo();
      expect(motor.volume, 0);
      expect(estado().volume, 60);
      player().alternarMudo();
      expect(motor.volume, 60);
      player().alternarMudo();
      player().definirVolume(30);
      expect(motor.volume, 30);
      expect(estado().mudo, isFalse);
    });
  });

  group('arquivo que não toca', () {
    test('é marcado e o player segue para o próximo', () async {
      motor.ruins.add('/m/b.mp3');
      await filaCom('abc', atual: 'a');
      await player().proxima();
      expect(estado().atual?.nome, 'c');
      expect([for (final f in estado().fila) f.falhou], [false, true, false]);
      expect(motor.tocando, isTrue);
    });

    test('se nenhum tocar, para em vez de ficar tentando', () async {
      motor.ruins.addAll(['/m/a.mp3', '/m/b.mp3']);
      await filaCom('ab', atual: 'a');
      expect(estado().tocando, isFalse);
      expect(estado().fila.every((f) => f.falhou), isTrue);
    });

    test('anterior pula o que falhou', () async {
      motor.ruins.add('/m/b.mp3');
      await filaCom('abc', atual: 'a');
      await player().proxima();
      await player().anterior();
      expect(estado().atual?.nome, 'a');
    });

    test('tentar de novo com o arquivo de volta tira a marca', () async {
      motor.ruins.add('/m/a.mp3');
      await filaCom('a', atual: 'a');
      motor.ruins.clear();
      await player().alternar();
      expect(estado().atual?.falhou, isFalse);
      expect(motor.tocando, isTrue);
    });

    test('em pausa, só marca e não pula', () async {
      motor.ruins.add('/m/a.mp3');
      player().adicionar([musica('a'), musica('b')]);
      await pumpEventQueue();
      expect(estado().atual?.nome, 'a');
      expect(estado().atual?.falhou, isTrue);
    });
  });

  test('uma abertura lenta não atrapalha a escolha seguinte', () async {
    await filaCom('abc', atual: 'a');
    motor.ruins.add('/m/b.mp3');
    final lenta = motor.esperas['/m/b.mp3'] = Completer();
    unawaited(player().tocarFaixa(id('b')));
    await player().tocarFaixa(id('a'));
    lenta.complete();
    await pumpEventQueue();
    expect(estado().atual?.nome, 'a');
    expect(estado().fila.any((f) => f.falhou), isFalse);
  });

  group('lembrar', () {
    test('a fila e a faixa são gravadas a cada mudança', () async {
      await filaCom('abc', atual: 'b');
      expect(preferencias.fila, ['/m/a.mp3', '/m/b.mp3', '/m/c.mp3']);
      expect(preferencias.faixaAtual, 1);
      player().moverParaInicio(id('c'));
      await pumpEventQueue();
      expect(preferencias.fila.first, '/m/c.mp3');
      expect(preferencias.faixaAtual, 2);
    });

    test('ao reabrir, volta em pausa', () async {
      preferencias
        ..fila = ['/m/a.mp3', '/m/clipe.mp4']
        ..faixaAtual = 1
        ..volume = 40;
      expect(estado().atual?.item.tipo, TipoItem.video);
      await pumpEventQueue();
      expect(motor.arquivo, '/m/clipe.mp4');
      expect(motor.tocando, isFalse);
      expect(motor.volume, 40);
      expect(estado().tocando, isFalse);
    });

    test('preferências sem sentido não impedem de abrir', () {
      preferencias
        ..fila = ['/m/a.mp3']
        ..faixaAtual = 9
        ..volume = -5;
      expect(estado().atual, isNull);
      expect(estado().volume, 0);
    });
  });

  group('arquivo que muda de lugar', () {
    test('corrige a fila sem interromper a música', () async {
      await filaCom('abc', atual: 'b');
      final abertos = motor.abertos.length;
      player().trocarCaminho('/m/b.mp3', '/m/Novo nome.mp3');
      expect(nomes(), ['a', 'Novo nome', 'c']);
      expect(estado().atual?.nome, 'Novo nome');
      expect(motor.abertos, hasLength(abertos));
      await pumpEventQueue();
      expect(preferencias.fila[1], '/m/Novo nome.mp3');
    });

    test('pasta: corrige tudo dentro, e só o que está dentro', () {
      player().adicionar([
        for (final c in ['/m/Rock/a.mp3', '/m/Rock/x/b.mp4', '/m/Rock2/c.mp3'])
          ItemArquivo(caminho: c, nome: p.basename(c), tipo: tipoDoArquivo(c)!),
      ]);
      player().trocarCaminho('/m/Rock', '/m/Antigas');
      expect(
        [for (final f in estado().fila) f.item.caminho.replaceAll(r'\', '/')],
        ['/m/Antigas/a.mp3', '/m/Antigas/x/b.mp4', '/m/Rock2/c.mp3'],
      );
      expect(estado().fila[1].item.tipo, TipoItem.video);
    });

    test('soltar e retomar volta ao mesmo ponto', () async {
      await filaCom('ab', atual: 'a');
      motor.posicaoEm(42);
      final retomar = await player().soltar();
      expect(motor.arquivo, isNull);
      expect(estado().atual?.nome, 'a');
      player().trocarCaminho('/m/a.mp3', '/m/z.mp3');
      retomar();
      await pumpEventQueue();
      expect(motor.arquivo, '/m/z.mp3');
      expect(motor.progresso.value.posicao, const Duration(seconds: 42));
      expect(motor.tocando, isTrue);
    });

    test('retomar em pausa continua em pausa', () async {
      await filaCom('a', atual: 'a');
      await player().alternar();
      (await player().soltar())();
      await pumpEventQueue();
      expect(motor.arquivo, '/m/a.mp3');
      expect(motor.tocando, isFalse);
    });

    test('se a pessoa trocar de faixa, retomar não atrapalha', () async {
      await filaCom('ab', atual: 'a');
      final retomar = await player().soltar();
      await player().proxima();
      retomar();
      await pumpEventQueue();
      expect(motor.arquivo, '/m/b.mp3');
    });
  });
}
