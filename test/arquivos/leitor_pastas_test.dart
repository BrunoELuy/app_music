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
}
