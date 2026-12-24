import 'dart:io';

import 'package:app_music/arquivos/item_arquivo.dart';
import 'package:app_music/arquivos/leitor_pastas.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory raiz;
  const leitor = LeitorPastasDisco();

  setUp(() => raiz = Directory.systemTemp.createTempSync('app_music_teste_'));
  tearDown(() => raiz.deleteSync(recursive: true));

  void arquivo(String nome) => File(p.join(raiz.path, nome)).createSync();
  void pasta(String nome) => Directory(p.join(raiz.path, nome)).createSync();

  Future<List<ItemArquivo>> ler(String caminho) async =>
      ((await leitor.ler([caminho]))[caminho]! as PastaLida).itens;

  test('pastas primeiro, depois só mp3 e mp4, em ordem natural', () async {
    ['10.mp3', '2.MP3', '3.Mp4', 'capa.jpg', 'semextensao'].forEach(arquivo);
    ['Rock 10', 'Rock 2', 'album.mp3'].forEach(pasta);

    final itens = await ler(raiz.path);

    expect(itens.map((i) => (i.nome, i.tipo)), [
      ('album.mp3', TipoItem.pasta),
      ('Rock 2', TipoItem.pasta),
      ('Rock 10', TipoItem.pasta),
      ('2.MP3', TipoItem.musica),
      ('3.Mp4', TipoItem.video),
      ('10.mp3', TipoItem.musica),
    ]);
  });

  test('esconde itens ocultos e pastas do sistema', () async {
    ['._faixa.mp3', 'faixa.mp3'].forEach(arquivo);
    [
      '.Trash-1000',
      r'$RECYCLE.BIN',
      'System Volume Information',
    ].forEach(pasta);
    expect((await ler(raiz.path)).map((i) => i.nome), ['faixa.mp3']);
  });

  test('nomes com acento e caminho longo', () async {
    var caminho = raiz.path;
    for (var i = 0; i < 6; i++) {
      caminho = p.join(caminho, 'Coleção de canções número $i ${'x' * 40}');
    }
    Directory(caminho).createSync(recursive: true);
    File(p.join(caminho, 'Não é ilusão.mp3')).createSync();
    expect(caminho.length, greaterThan(300));

    final item = (await ler(caminho)).single;
    expect(item.nome, 'Não é ilusão.mp3');
    expect(item.caminho, p.join(caminho, 'Não é ilusão.mp3'));
    expect(File(item.caminho).existsSync(), isTrue);
  });

  test('a falha de uma pasta não atrapalha as outras', () async {
    arquivo('a.mp3');
    final sumiu = p.join(raiz.path, 'sumiu');

    final resultados = await leitor.ler([sumiu, raiz.path]);

    expect(
      resultados[sumiu],
      isA<FalhaLeitura>().having(
        (f) => f.motivo,
        'motivo',
        MotivoFalha.naoExiste,
      ),
    );
    expect(resultados[raiz.path], isA<PastaLida>());
  });

  test('lê as músicas das subpastas na ordem da árvore', () async {
    pasta('2 Samba');
    pasta('10 Rock');
    pasta(p.join('10 Rock', 'Ao vivo'));
    arquivo('solta.mp3');
    arquivo(p.join('2 Samba', 'b.MP4'));
    arquivo(p.join('10 Rock', 'a.mp3'));
    arquivo(p.join('10 Rock', 'capa.jpg'));
    arquivo(p.join('10 Rock', 'Ao vivo', 'show.mp3'));

    final musicas = await leitor.lerMusicas(raiz.path);

    expect(
      [for (final m in musicas.itens) m.nome],
      ['b.MP4', 'show.mp3', 'a.mp3', 'solta.mp3'],
    );
    expect(musicas.houveFalha, isFalse);
  });

  test('atalho para a pasta de cima não prende a leitura', () async {
    pasta('Rock');
    arquivo(p.join('Rock', 'a.mp3'));
    final atalho = p.join(raiz.path, 'Rock', 'volta');
    if (Platform.isWindows) {
      // Junção: não exige permissão especial, ao contrário de link comum.
      final feito = Process.runSync('cmd', [
        '/c',
        'mklink',
        '/J',
        atalho,
        raiz.path,
      ]);
      expect(feito.exitCode, 0);
      addTearDown(() => Directory(atalho).deleteSync());
    } else {
      Link(atalho).createSync(raiz.path);
    }

    final musicas = await leitor.lerMusicas(raiz.path);
    expect([for (final m in musicas.itens) m.nome], ['a.mp3']);
  });

  test('ler as músicas de uma pasta que sumiu avisa a falha', () async {
    final musicas = await leitor.lerMusicas(p.join(raiz.path, 'sumiu'));
    expect(musicas.itens, isEmpty);
    expect(musicas.houveFalha, isTrue);
  });
}
