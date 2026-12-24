import 'package:app_music/arquivos/caminhos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  final rock = p.join('/m', 'Rock');

  test('estaEm não confunde nomes que começam igual', () {
    expect(estaEm(rock, rock), isTrue);
    expect(estaEm(rock, p.join(rock, 'a', 'b.mp3')), isTrue);
    expect(estaEm(rock, p.join('/m', 'Rock MD', 'a.mp3')), isFalse);
  });
}
