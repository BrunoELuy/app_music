import 'package:app_music/arquivos/simplificar.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('tira maiúsculas e acentos', () {
    expect(simplificar('ÁGUA de Março'), 'agua de marco');
    expect(simplificar('Señor Müller'), 'senor muller');
  });

  test('acento separado da letra também sai', () {
    expect(simplificar('A\u0301gua'), 'agua');
  });

  test('o resto fica como está', () {
    expect(simplificar('01 - 東京 🎵 (ao vivo)'), '01 - 東京 🎵 (ao vivo)');
  });
}
