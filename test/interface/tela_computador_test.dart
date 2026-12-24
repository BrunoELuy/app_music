import 'package:app_music/arquivos/arvore_controller.dart';
import 'package:app_music/interface/aplicativo.dart';
import 'package:app_music/interface/seletor_pasta.dart';
import 'package:app_music/preferencias/preferencias.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../leitor_falso.dart';

void main() {
  late LeitorFalso leitor;
  late PreferenciasEmMemoria preferencias;
  String? escolhida;

  setUp(() {
    leitor = LeitorFalso({
      '/m': ['Rock/', 'solta.mp3'],
      '/m/Rock': ['1.mp3', 'clipe.mp4'],
    });
    preferencias = PreferenciasEmMemoria();
    escolhida = '/m';
  });

  Future<void> abrir(
    WidgetTester tester, {
    Size janela = const Size(1200, 700),
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = janela;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          preferenciasProvider.overrideWithValue(preferencias),
          leitorPastasProvider.overrideWithValue(leitor),
          seletorPastaProvider.overrideWithValue((_) async => escolhida),
        ],
        child: const Aplicativo(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('cancelar a escolha não muda nada', (tester) async {
    escolhida = null;
    await abrir(tester);
    await tester.tap(find.text('Selecionar pasta'));
    await tester.pumpAndSettle();
    expect(find.text('Selecionar pasta'), findsOneWidget);
    expect(leitor.lidas, isEmpty);
  });
}
