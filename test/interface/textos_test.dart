import 'package:app_music/interface/textos.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('tempo com e sem horas', () {
    expect(textoTempo(Duration.zero), '0:00');
    expect(textoTempo(const Duration(minutes: 3, seconds: 7)), '3:07');
    expect(
      textoTempo(const Duration(hours: 1, minutes: 3, seconds: 7)),
      '1:03:07',
    );
  });
}
