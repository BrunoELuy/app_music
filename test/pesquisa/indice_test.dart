import 'package:app_music/arquivos/item_arquivo.dart';
import 'package:app_music/pesquisa/indice.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  List<String> procurar(List<String> nomes, String termo) => [
    for (final item in Indice([
      for (final nome in nomes)
        ItemArquivo(caminho: '/m/$nome', nome: nome, tipo: TipoItem.musica),
    ]).procurar(termo))
      item.nome,
  ];

  test('acha por um pedaço do nome, na ordem em que vieram', () {
    expect(procurar(['Tempo.mp3', 'Outra.mp3', 'Contratempo.mp3'], 'temp'), [
      'Tempo.mp3',
      'Contratempo.mp3',
    ]);
  });

  test('não diferencia maiúsculas nem acentos, dos dois lados', () {
    expect(procurar(['Águas de Março.mp3'], 'AGUAS marco'), hasLength(1));
    expect(procurar(['Aguas de Marco.mp3'], 'águas março'), hasLength(1));
  });

  test('todas as palavras precisam estar, em qualquer ordem', () {
    const nomes = ['Legião Urbana - Tempo Perdido.mp3', 'Tempo Bom.mp3'];
    expect(procurar(nomes, 'perdido legi'), [nomes[0]]);
    expect(procurar(nomes, 'tempo   '), nomes);
    expect(procurar(nomes, 'tempo ruim'), isEmpty);
  });

  test('a extensão não conta', () {
    expect(procurar(['Faixa.mp3', 'Clipe.mp4'], 'mp'), isEmpty);
    expect(procurar(['Ao vivo.mp4.mp3'], 'mp4'), hasLength(1));
  });

  test('sinais são procurados como estão escritos', () {
    expect(procurar(['Faixa (2).mp3', 'Faixa 2.mp3'], '(2)'), [
      'Faixa (2).mp3',
    ]);
    expect(procurar(['Faixa.mp3'], '.*'), isEmpty);
  });
}
