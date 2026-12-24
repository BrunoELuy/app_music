import 'package:app_music/preferencias/preferencias.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('sem nada gravado', () async {
    final p = await PreferenciasGravadas.carregar();
    expect(p.fila, isEmpty);
    expect(p.faixaAtual, isNull);
  });

  test('fila e faixa voltam na próxima abertura', () async {
    final antes = await PreferenciasGravadas.carregar();
    await antes.salvarFila(['/m/Não é.mp3', '/m/b.mp4'], 1);

    final depois = await PreferenciasGravadas.carregar();
    expect(depois.fila, ['/m/Não é.mp3', '/m/b.mp4']);
    expect(depois.faixaAtual, 1);
  });

  test('fila sem faixa atual esquece a anterior', () async {
    final antes = await PreferenciasGravadas.carregar();
    await antes.salvarFila(['/m/a.mp3'], 0);
    await antes.salvarFila([], null);

    final depois = await PreferenciasGravadas.carregar();
    expect(depois.fila, isEmpty);
    expect(depois.faixaAtual, isNull);
  });
}
