import 'package:app_music/arquivos/nomes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('nomes comuns servem', () {
    for (final nome in [
      'Faixa 1',
      'Não é ilusão',
      '日本 🎵',
      'AC.DC',
      "#1 100% 'ao vivo' (2) & mais",
      ' espaço no começo',
      'Concerto',
      'com10',
      'a' * 255,
    ]) {
      expect(problemaNoNome(nome), isNull, reason: nome);
    }
  });

  test('nomes que o Windows não aceita', () {
    void recusa(ProblemaNome problema, List<String> nomes) {
      for (final nome in nomes) {
        expect(problemaNoNome(nome), problema, reason: '"$nome"');
      }
    }

    recusa(ProblemaNome.vazio, ['', '   ']);
    recusa(ProblemaNome.caractere, [
      for (final c in r'\/:*?"<>|'.split('')) 'a${c}b',
      'quebra\nde linha',
      '../fora',
    ]);
    recusa(ProblemaNome.pontoOuEspacoNoFim, ['nome.', 'nome ', 'nome. ']);
    recusa(ProblemaNome.comecaComPonto, ['.escondida', '.', '..']);
    recusa(ProblemaNome.reservado, [
      'CON',
      'nul',
      'Com1',
      'LPT9',
      'aux.ao vivo',
      'con .x',
    ]);
    recusa(ProblemaNome.longo, ['a' * 256]);
  });

  test('a extensão conta no tamanho', () {
    expect(problemaNoNome('a' * 251, extensao: '.mp3'), isNull);
    expect(problemaNoNome('a' * 252, extensao: '.mp3'), ProblemaNome.longo);
  });

  test('extensão: só em arquivos', () {
    expect(separarExtensao('a.b.MP3', ehPasta: false), ('a.b', '.MP3'));
    expect(separarExtensao('AC.DC', ehPasta: true), ('AC.DC', ''));
  });
}
