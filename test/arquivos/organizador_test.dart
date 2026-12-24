import 'dart:io';

import 'package:app_music/arquivos/caminhos.dart';
import 'package:app_music/arquivos/organizador.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory raiz;

  setUp(() => raiz = Directory.systemTemp.createTempSync('app_music_teste_'));
  tearDown(() => raiz.deleteSync(recursive: true));

  String em(String relativo) => p.joinAll([raiz.path, ...relativo.split('/')]);

  void arquivo(String relativo, [String? conteudo]) {
    final f = File(caminhoDoSistema(em(relativo)));
    f.parent.createSync(recursive: true);
    f.writeAsStringSync(conteudo ?? 'conteúdo de $relativo');
  }

  void pasta(String relativo) =>
      Directory(em(relativo)).createSync(recursive: true);

  String ler(String relativo) =>
      File(caminhoDoSistema(em(relativo))).readAsStringSync();

  /// Tudo o que há no disco, com maiúsculas como estão gravadas. Inclui o que
  /// estiver escondido, para nenhum provisório passar despercebido.
  List<String> tudo() => [
    for (final e in raiz.listSync(recursive: true, followLinks: false))
      p.relative(e.path, from: raiz.path).replaceAll(r'\', '/') +
          (e is Directory ? '/' : ''),
  ]..sort();

  Matcher falha(MotivoMudanca motivo) =>
      isA<NaoMudou>().having((r) => r.motivo, 'motivo', motivo);

  /// As regras são as mesmas nos dois jeitos de mudar.
  for (final (jeito, organizador) in [
    ('no mesmo disco', const OrganizadorDisco()),
    ('entre discos', const OrganizadorDisco(fingirOutroDisco: true)),
  ]) {
    Future<ResultadoMudanca> mudar(String de, String para) =>
        organizador.mudar(em(de), em(para));

    group(jeito, () {
      test('move um arquivo com o conteúdo intacto', () async {
        arquivo('a.mp3', 'som');
        pasta('Rock');
        final r = await mudar('a.mp3', 'Rock/a.mp3');
        expect((r as Mudou).para, em('Rock/a.mp3'));
        expect(tudo(), ['Rock/', 'Rock/a.mp3']);
        expect(ler('Rock/a.mp3'), 'som');
      });

      test('move uma pasta com tudo dentro, até o que não é música', () async {
        arquivo('Rock/a.mp3');
        arquivo('Rock/capa.jpg');
        arquivo('Rock/.escondido');
        arquivo('Rock/Ao vivo/Disco 2/b.mp4');
        pasta('Rock/vazia');
        pasta('Antigas');
        final r = await mudar('Rock', 'Antigas/Rock');
        expect(r, isA<Mudou>());
        expect((r as Mudou).sobrouOriginal, isFalse);
        expect(tudo(), [
          'Antigas/',
          'Antigas/Rock/',
          'Antigas/Rock/.escondido',
          'Antigas/Rock/Ao vivo/',
          'Antigas/Rock/Ao vivo/Disco 2/',
          'Antigas/Rock/Ao vivo/Disco 2/b.mp4',
          'Antigas/Rock/a.mp3',
          'Antigas/Rock/capa.jpg',
          'Antigas/Rock/vazia/',
        ]);
        expect(
          ler('Antigas/Rock/Ao vivo/Disco 2/b.mp4'),
          'conteúdo de Rock/Ao vivo/Disco 2/b.mp4',
        );
      });

      test('nunca substitui um arquivo', () async {
        arquivo('a.mp3', 'nova');
        arquivo('Rock/a.mp3', 'antiga');
        arquivo('Rock/a (2).mp3', 'outra');
        final antes = tudo();
        final r = await mudar('a.mp3', 'Rock/a.mp3');
        expect((r as Conflito).livre, em('Rock/a (3).mp3'));
        expect(tudo(), antes);
        expect(ler('Rock/a.mp3'), 'antiga');
        expect(ler('a.mp3'), 'nova');
      });

      test('nunca substitui nem mistura pastas, mesmo a vazia', () async {
        arquivo('Rock/a.mp3');
        arquivo('Antigas/Rock/b.mp3');
        pasta('Novas/Rock');
        final antes = tudo();
        for (final destino in ['Antigas', 'Novas']) {
          final r = await mudar('Rock', '$destino/Rock');
          expect((r as Conflito).livre, em('$destino/Rock (2)'));
        }
        expect(tudo(), antes);
      });

      test('arquivo e pasta com o mesmo nome também é conflito', () async {
        arquivo('a.mp3');
        pasta('Rock/a.mp3');
        expect(await mudar('a.mp3', 'Rock/a.mp3'), isA<Conflito>());
      });

      test('pasta não vai para dentro dela mesma', () async {
        arquivo('Rock/Ao vivo/a.mp3');
        final antes = tudo();
        for (final destino in ['Rock/Rock', 'Rock/Ao vivo/Rock']) {
          expect(await mudar('Rock', destino), falha(MotivoMudanca.dentroDeSi));
        }
        expect(tudo(), antes);
      });

      test('pasta com nome parecido não é "dentro dela mesma"', () async {
        arquivo('Rock/a.mp3');
        pasta('Rock MD');
        expect(await mudar('Rock', 'Rock MD/Rock'), isA<Mudou>());
      });

      test('origem ou destino que sumiu', () async {
        arquivo('a.mp3');
        expect(
          await mudar('nada.mp3', 'b.mp3'),
          falha(MotivoMudanca.naoExiste),
        );
        expect(
          await mudar('a.mp3', 'Sumiu/a.mp3'),
          falha(MotivoMudanca.destinoSumiu),
        );
        expect(tudo(), ['a.mp3']);
      });

      test('acentos, emoji e caminho longo', () async {
        final longa = [
          for (var i = 0; i < 6; i++) 'Coleção $i ${'x' * 45}',
        ].join('/');
        arquivo('$longa/Não é ilusão 🎵.mp3', 'som');
        arquivo('$longa/Disco/b.mp3', 'b');
        expect(em(longa).length, greaterThan(300));

        var r = await mudar(
          '$longa/Não é ilusão 🎵.mp3',
          '$longa/Disco/É 日本.mp3',
        );
        expect(r, isA<Mudou>());
        r = await mudar('$longa/Disco', '$longa/Discó');
        expect(r, isA<Mudou>());
        expect(ler('$longa/Discó/É 日本.mp3'), 'som');
        expect(ler('$longa/Discó/b.mp3'), 'b');
      });

      test('ir e voltar deixa tudo como estava', () async {
        arquivo('Rock/a.mp3');
        arquivo('Rock/Ao vivo/b.mp3');
        pasta('Antigas');
        final antes = tudo();
        final data = DateTime(2003, 5, 17, 10, 30);
        File(em('Rock/a.mp3')).setLastModifiedSync(data);
        await mudar('Rock', 'Antigas/Rock');
        await mudar('Antigas/Rock', 'Rock');
        expect(tudo(), antes);
        expect(File(em('Rock/a.mp3')).lastModifiedSync(), data);
      });

      test(
        'vários ao mesmo tempo para o mesmo nome: só um vence',
        () async {
          pasta('Rock');
          for (var i = 0; i < 6; i++) {
            arquivo('$i/a.mp3', 'som $i');
          }
          final respostas = await Future.wait([
            for (var i = 0; i < 6; i++) mudar('$i/a.mp3', 'Rock/a.mp3'),
          ]);
          expect(respostas.whereType<Mudou>(), hasLength(1));
          expect(
            respostas.whereType<Conflito>(),
            hasLength(5),
            reason: '$respostas',
          );
          expect(tudo().where((c) => c.endsWith('.mp3')), hasLength(6));
        },
        skip: !Platform.isWindows,
      );
    });
  }

  const organizador = OrganizadorDisco();

  group('renomear', () {
    test('só maiúsculas e minúsculas, em arquivo e pasta', () async {
      arquivo('rock/faixa.mp3', 'som');
      expect(
        await organizador.mudar(em('rock/faixa.mp3'), em('rock/FAIXA.mp3')),
        isA<Mudou>(),
      );
      expect(await organizador.mudar(em('rock'), em('Rock')), isA<Mudou>());
      expect(tudo(), ['Rock/', 'Rock/FAIXA.mp3']);
      expect(ler('Rock/FAIXA.mp3'), 'som');
    });

    test('para o mesmo nome não faz nada', () async {
      arquivo('a.mp3');
      expect(await organizador.mudar(em('a.mp3'), em('a.mp3')), isA<Mudou>());
      expect(tudo(), ['a.mp3']);
    });

    test(
      'nome que só difere nas maiúsculas de outro item é conflito',
      () async {
        arquivo('a.mp3', '1');
        arquivo('b.mp3', '2');
        final r = await organizador.mudar(em('a.mp3'), em('B.mp3'));
        expect(r, isA<Conflito>());
        expect(ler('b.mp3'), '2');
      },
      skip: !Platform.isWindows,
    );
  });

  group('no Windows', () {
    test('atalho que leva para dentro da própria pasta', () async {
      arquivo('Rock/Ao vivo/a.mp3');
      final feito = Process.runSync('cmd', [
        '/c',
        'mklink',
        '/J',
        em('atalho'),
        em('Rock/Ao vivo'),
      ]);
      expect(feito.exitCode, 0);
      for (final o in [
        organizador,
        const OrganizadorDisco(fingirOutroDisco: true),
      ]) {
        expect(
          await o.mudar(em('Rock'), em('atalho/Rock')),
          falha(MotivoMudanca.dentroDeSi),
        );
      }
      expect(ler('Rock/Ao vivo/a.mp3'), isNotEmpty);
      Directory(em('atalho')).deleteSync();
    });

    test('entre discos, pasta com atalho dentro não é copiada', () async {
      arquivo('Rock/a.mp3');
      arquivo('Outra/b.mp3');
      pasta('Destino');
      Process.runSync('cmd', [
        '/c',
        'mklink',
        '/J',
        em('Rock/atalho'),
        em('Outra'),
      ]);
      final r = await const OrganizadorDisco(
        fingirOutroDisco: true,
      ).mudar(em('Rock'), em('Destino/Rock'));
      expect(r, falha(MotivoMudanca.outro));
      expect(ler('Rock/a.mp3'), isNotEmpty);
      expect(ler('Outra/b.mp3'), isNotEmpty);
      expect(Directory(em('Destino')).listSync(), isEmpty);
      Directory(em('Rock/atalho')).deleteSync();
    });

    test('arquivo somente leitura muda de disco', () async {
      arquivo('a.mp3', 'som');
      pasta('Rock');
      Process.runSync('attrib', ['+R', em('a.mp3')]);
      final r = await const OrganizadorDisco(
        fingirOutroDisco: true,
      ).mudar(em('a.mp3'), em('Rock/a.mp3'));
      expect(r, isA<Mudou>());
      expect(tudo(), ['Rock/', 'Rock/a.mp3']);
      Process.runSync('attrib', ['-R', em('Rock/a.mp3')]);
    });

    test(
      'arquivo preso por outro programa: nada muda e nada se perde',
      () async {
        arquivo('Rock/a.mp3', 'som');
        arquivo('Rock/b.mp3', 'b');
        pasta('Destino');
        final antes = tudo();
        final preso = await _prender(em('Rock/a.mp3'));
        addTearDown(preso.kill);
        for (final o in [
          organizador,
          const OrganizadorDisco(fingirOutroDisco: true),
        ]) {
          final r = await o.mudar(em('Rock/a.mp3'), em('Destino/a.mp3'));
          expect(
            r,
            anyOf(
              falha(MotivoMudanca.emUso),
              falha(MotivoMudanca.semPermissao),
            ),
          );
        }
        final r = await organizador.mudar(em('Rock'), em('Destino/Rock'));
        expect(r, isA<NaoMudou>());
        expect(tudo(), antes);

        preso.kill();
        await preso.exitCode;
        expect(ler('Rock/a.mp3'), 'som');
        expect(
          await organizador.mudar(em('Rock'), em('Destino/Rock')),
          isA<Mudou>(),
        );
      },
    );
  }, skip: !Platform.isWindows);
}

/// Abre o arquivo em outro processo sem dividir com ninguém.
Future<Process> _prender(String caminho) async {
  final processo = await Process.start('powershell', [
    '-NoProfile',
    '-Command',
    "\$f=[IO.File]::Open('$caminho','Open','Read','None'); 'preso'; "
        'Start-Sleep 60',
  ]);
  await processo.stdout.first;
  return processo;
}
