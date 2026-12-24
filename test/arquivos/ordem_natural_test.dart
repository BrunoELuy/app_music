import 'package:app_music/arquivos/ordem_natural.dart';
import 'package:flutter_test/flutter_test.dart';

List<String> ordenar(List<String> nomes) =>
    (nomes.map(ChaveNatural.new).toList()..sort()).map((c) => c.nome).toList();

void main() {
  test('números em ordem de valor', () {
    expect(ordenar(['10 b', '2 a', '1 c', 'Faixa 12', 'Faixa 3']), [
      '1 c',
      '2 a',
      '10 b',
      'Faixa 3',
      'Faixa 12',
    ]);
  });

  test('zeros à esquerda não mudam o valor', () {
    expect(ordenar(['010', '9', '002', '000']), ['000', '002', '9', '010']);
  });

  test('ignora maiúsculas e acentos', () {
    expect(ordenar(['Zé', 'banana', 'Água', 'abelha', 'A\u0301rvore']), [
      'abelha',
      'Água',
      'A\u0301rvore',
      'banana',
      'Zé',
    ]);
  });

  test('aguenta sequências enormes de dígitos', () {
    final grande = '9' * 60;
    expect(ordenar(['1$grande', grande]), [grande, '1$grande']);
  });

  test('nomes equivalentes têm ordem fixa', () {
    expect(ordenar(['a1', 'A1', 'a01']), ordenar(['a01', 'A1', 'a1']));
  });
}
