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

  test('nomes parecidos continuam a contagem', () {
    List<String> tres(String nome, {bool ehPasta = false}) =>
        nomesParecidos(nome, ehPasta: ehPasta).take(3).toList();
    expect(tres('a.mp3'), ['a (2).mp3', 'a (3).mp3', 'a (4).mp3']);
    expect(tres('a (9).mp3').first, 'a (10).mp3');
    expect(tres('AC.DC', ehPasta: true).first, 'AC.DC (2)');
    expect(tres('Show (1998).mp3').first, 'Show (1999).mp3');
    expect(tres('${'x' * 251}.mp3').first.length, 255);
  });
}
