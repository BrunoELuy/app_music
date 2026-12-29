import 'dart:async';
import 'dart:io';

import 'package:app_music/arquivos/aparelho.dart';
import 'package:app_music/arquivos/arvore_controller.dart';
import 'package:app_music/arquivos/estado_arvore.dart';
import 'package:app_music/arquivos/organizador.dart';
import 'package:app_music/organizacao/organizacao.dart';
import 'package:app_music/player/player_controller.dart';
import 'package:app_music/preferencias/preferencias.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../aparelho_falso.dart';
import '../player/motor_falso.dart';

/// Segura o arquivo aberto como um player que não divide com ninguém. No
/// Windows, isso impede de renomear e mover.
class MotorQueSegura extends MotorFalso {
  RandomAccessFile? _preso;

  /// Quantas vezes o arquivo teve de ser solto.
  int paradas = 0;

  @override
  Future<bool> abrir(
    String caminho, {
    required bool tocar,
    Duration posicao = Duration.zero,
  }) async {
    _soltar();
    if (!File(caminho).existsSync()) return false;
    _preso = File(caminho).openSync();
    return super.abrir(caminho, tocar: tocar, posicao: posicao);
  }

  @override
  Future<void> parar() {
    paradas++;
    _soltar();
    return super.parar();
  }

  @override
  Future<void> encerrar() async => _soltar();

  void _soltar() {
    _preso?.closeSync();
    _preso = null;
  }
}

/// Espera o teste mandar antes de responder.
class OrganizadorLento implements Organizador {
  final liberar = Completer<void>();

  @override
  Future<ResultadoMudanca> mudar(String de, String para) async {
    await liberar.future;
    return Mudou(para);
  }
}

/// Tudo aqui é de verdade, menos o som: disco, árvore, fila e organizador.
void main() {
  late Directory raiz;
  late MotorQueSegura motor;
  late PreferenciasEmMemoria preferencias;

  setUp(() {
    raiz = Directory.systemTemp.createTempSync('app_music_teste_');
    motor = MotorQueSegura();
    preferencias = PreferenciasEmMemoria();
    for (final nome in [
      'Rock/a.mp3',
      'Rock/b.mp3',
      'Rock/Ao vivo/show.mp4',
      'Samba/a.mp3',
      'solta.mp3',
    ]) {
      File(p.join(raiz.path, p.normalize(nome)))
        ..parent.createSync(recursive: true)
        ..writeAsStringSync(nome);
    }
  });
  tearDown(() async {
    await motor.encerrar();
    raiz.deleteSync(recursive: true);
  });

  String em(String relativo) => p.joinAll([raiz.path, ...relativo.split('/')]);

  Future<ProviderContainer> criar({
    Organizador? organizador,
    Aparelho? aparelho,
  }) async {
    final c = ProviderContainer.test(
      overrides: [
        preferenciasProvider.overrideWithValue(preferencias),
        motorProvider.overrideWithValue(motor),
        if (organizador != null)
          organizadorProvider.overrideWithValue(organizador),
        if (aparelho != null) aparelhoProvider.overrideWithValue(aparelho),
      ],
    );
    c.listen(arvoreProvider, (_, _) {});
    await c.read(arvoreProvider.notifier).abrirRaiz(raiz.path);
    return c;
  }

  Future<void> tocar(ProviderContainer c, List<String> arquivos) async {
    preferencias.fila = [for (final a in arquivos) em(a)];
    preferencias.faixaAtual = 0;
    c.read(playerProvider);
    await pumpEventQueue();
    await c.read(playerProvider.notifier).alternar();
    motor.posicaoEm(95);
  }

  List<String> fila(ProviderContainer c) => [
    for (final f in c.read(playerProvider).fila)
      p.relative(f.item.caminho, from: raiz.path).replaceAll(r'\', '/'),
  ];

  List<String> arvore(ProviderContainer c) => [
    for (final l in c.read(arvoreProvider).linhas)
      if (l is LinhaItem) l.item.nome,
  ];

  test('renomear a música que está tocando continua do mesmo ponto', () async {
    final c = await criar();
    await tocar(c, ['solta.mp3', 'Rock/a.mp3']);

    final r = await c
        .read(organizacaoProvider)
        .mudar(em('solta.mp3'), em('presa.mp3'));
    await pumpEventQueue();

    expect(r, isA<Mudou>());
    expect(File(em('presa.mp3')).readAsStringSync(), 'solta.mp3');
    expect(File(em('solta.mp3')).existsSync(), isFalse);
    expect(fila(c), ['presa.mp3', 'Rock/a.mp3']);
    expect(motor.tocando, isTrue);
    expect(motor.progresso.value.posicao, const Duration(seconds: 95));
    // Só o Windows exige soltar o arquivo; nos outros, ele segue aberto.
    expect(motor.arquivo, em(Platform.isWindows ? 'presa.mp3' : 'solta.mp3'));
    expect(motor.paradas, Platform.isWindows ? 1 : 0);
    expect(arvore(c), contains('presa.mp3'));
  });

  test('mover a pasta da música que está tocando', () async {
    final c = await criar();
    await tocar(c, ['Rock/Ao vivo/show.mp4', 'Rock/b.mp3', 'solta.mp3']);

    final r = await c
        .read(organizacaoProvider)
        .mudar(em('Rock'), em('Samba/Rock'));
    await pumpEventQueue();

    expect(r, isA<Mudou>());
    expect(fila(c), [
      'Samba/Rock/Ao vivo/show.mp4',
      'Samba/Rock/b.mp3',
      'solta.mp3',
    ]);
    if (Platform.isWindows) {
      expect(motor.arquivo, em('Samba/Rock/Ao vivo/show.mp4'));
    } else {
      expect(motor.paradas, 0);
    }
    expect(motor.progresso.value.posicao, const Duration(seconds: 95));
    expect(motor.tocando, isTrue);
    expect(preferencias.fila.first, em('Samba/Rock/Ao vivo/show.mp4'));
    expect(arvore(c), ['Samba', 'solta.mp3']);
  });

  test('mudar outro arquivo não interrompe a música', () async {
    final c = await criar();
    await tocar(c, ['Rock/a.mp3']);
    await c
        .read(organizacaoProvider)
        .mudar(em('Rock/b.mp3'), em('Samba/b.mp3'));
    expect(motor.paradas, 0);
    expect(motor.progresso.value.posicao, const Duration(seconds: 95));
  });

  test('conflito não mexe em nada nem interrompe a música', () async {
    final c = await criar();
    await tocar(c, ['Rock/a.mp3']);
    final r = await c
        .read(organizacaoProvider)
        .mudar(em('Rock/a.mp3'), em('Samba/a.mp3'));
    expect((r as Conflito).livre, em('Samba/a (2).mp3'));
    expect(File(em('Samba/a.mp3')).readAsStringSync(), 'Samba/a.mp3');
    expect(fila(c), ['Rock/a.mp3']);
    expect(motor.arquivo, em('Rock/a.mp3'));
    expect(motor.paradas, 0);
  });

  test('desfazer volta disco, fila e árvore, com a música tocando', () async {
    final c = await criar();
    await c.read(arvoreProvider.notifier).alternarPasta(em('Rock'));
    await tocar(c, ['Rock/a.mp3', 'Rock/Ao vivo/show.mp4']);
    final antes = arvore(c);
    final organizacao = c.read(organizacaoProvider);

    await organizacao.mudar(em('Rock'), em('Samba/Rock'));
    await pumpEventQueue();
    motor.posicaoEm(120);
    final volta = await organizacao.mudar(em('Samba/Rock'), em('Rock'));
    await pumpEventQueue();

    expect(
      volta,
      isA<Mudou>(),
      reason: volta is NaoMudou ? '${volta.motivo}' : '',
    );
    expect(fila(c), ['Rock/a.mp3', 'Rock/Ao vivo/show.mp4']);
    expect(motor.arquivo, em('Rock/a.mp3'));
    expect(motor.progresso.value.posicao, const Duration(seconds: 120));
    expect(arvore(c).toSet(), containsAll({'Rock', 'Samba', 'solta.mp3'}));
    expect(File(em('Rock/Ao vivo/show.mp4')).existsSync(), isTrue);
    expect(antes, contains('a.mp3'));
  });

  test('desfazer com o lugar antigo ocupado não substitui', () async {
    final c = await criar();
    final organizacao = c.read(organizacaoProvider);
    await organizacao.mudar(em('solta.mp3'), em('Rock/solta.mp3'));
    File(em('solta.mp3')).writeAsStringSync('outra');
    final volta = await organizacao.mudar(
      em('Rock/solta.mp3'),
      em('solta.mp3'),
    );
    expect(volta, isA<Conflito>());
    expect(File(em('solta.mp3')).readAsStringSync(), 'outra');
    expect(File(em('Rock/solta.mp3')).readAsStringSync(), 'solta.mp3');
  });

  test('só maiúsculas, com a música tocando', () async {
    final c = await criar();
    await tocar(c, ['solta.mp3']);
    final r = await c
        .read(organizacaoProvider)
        .mudar(em('solta.mp3'), em('SOLTA.mp3'));
    await pumpEventQueue();
    expect(r, isA<Mudou>());
    expect(fila(c), ['SOLTA.mp3']);
    expect(arvore(c), contains('SOLTA.mp3'));
    expect(motor.tocando, isTrue);
  });

  test(
    'bloqueio de outro programa: avisa e retoma a música',
    () async {
      final c = await criar();
      await tocar(c, ['Rock/a.mp3']);
      final outro = File(em('Rock/b.mp3')).openSync();
      addTearDown(outro.closeSync);
      final r = await c
          .read(organizacaoProvider)
          .mudar(em('Rock'), em('Samba/Rock'));
      await pumpEventQueue();
      expect(r, isA<NaoMudou>());
      expect(fila(c), ['Rock/a.mp3']);
      expect(motor.arquivo, em('Rock/a.mp3'));
      expect(motor.tocando, isTrue);
      expect(motor.progresso.value.posicao, const Duration(seconds: 95));
    },
    skip: !Platform.isWindows,
  );

  test('renomear pasta aberta mantém tudo aberto e selecionado', () async {
    final c = await criar();
    await c
        .read(arvoreProvider.notifier)
        .localizar(em('Rock/Ao vivo/show.mp4'));
    await c.read(organizacaoProvider).mudar(em('Rock'), em('Antigas'));
    expect(arvore(c), [
      'Antigas',
      'Ao vivo',
      'show.mp4',
      'a.mp3',
      'b.mp3',
      'Samba',
      'solta.mp3',
    ]);
    expect(c.read(arvoreProvider).selecionado, em('Antigas/Ao vivo/show.mp4'));
  });

  test('uma mudança por vez', () async {
    final lento = OrganizadorLento();
    final c = await criar(organizador: lento);
    final organizacao = c.read(organizacaoProvider);
    final primeira = organizacao.mudar(em('Rock'), em('Rock 2'));
    final segunda = await organizacao.mudar(em('Samba'), em('Samba 2'));
    expect((segunda as NaoMudou).motivo, MotivoMudanca.ocupado);
    lento.liberar.complete();
    expect(await primeira, isA<Mudou>());
  });

  test('avisa o celular dos dois caminhos, só quando muda', () async {
    final aparelho = AparelhoFalso();
    final c = await criar(aparelho: aparelho);
    final organizacao = c.read(organizacaoProvider);

    await organizacao.mudar(em('Rock/a.mp3'), em('Samba/a.mp3'));
    expect(aparelho.avisados, isEmpty, reason: 'já existe lá');

    await organizacao.mudar(em('solta.mp3'), em('nova.mp3'));
    expect(aparelho.avisados, [
      [em('solta.mp3'), em('nova.mp3')],
    ]);

    // O aviso não pode estragar uma mudança que deu certo.
    aparelho.erro = Exception('sem resposta');
    expect(
      await organizacao.mudar(em('nova.mp3'), em('outra.mp3')),
      isA<Mudou>(),
    );
    await pumpEventQueue();
  });
}
