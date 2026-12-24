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

  test('depoisDaMudanca troca o item e o que está dentro dele', () {
    final novo = p.join('/m', 'Antigas', 'Rock');
    String muda(String caminho) => depoisDaMudanca(caminho, rock, novo);
    expect(muda(rock), novo);
    expect(muda(p.join(rock, 'x', 'a.mp3')), p.join(novo, 'x', 'a.mp3'));
    final outra = p.join('/m', 'Rock MD', 'a.mp3');
    expect(muda(outra), outra);
  });
}
