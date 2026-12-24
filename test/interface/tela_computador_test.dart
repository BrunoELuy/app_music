import 'dart:ui';

import 'package:app_music/arquivos/arvore_controller.dart';
import 'package:app_music/interface/aplicativo.dart';
import 'package:app_music/interface/computador/painel_dividido.dart';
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

  double esquerdaDoSeparador(WidgetTester tester) =>
      tester.getTopLeft(find.byKey(const Key('separador'))).dx;

  testWidgets('primeira vez: botão grande leva à árvore', (tester) async {
    await abrir(tester);
    expect(find.byType(PainelDividido), findsNothing);

    await tester.tap(find.text('Selecionar pasta'));
    await tester.pumpAndSettle();
    expect(find.text('m'), findsOneWidget);
    expect(find.text('Rock'), findsOneWidget);
  });

  testWidgets('cancelar a escolha não muda nada', (tester) async {
    escolhida = null;
    await abrir(tester);
    await tester.tap(find.text('Selecionar pasta'));
    await tester.pumpAndSettle();
    expect(find.text('Selecionar pasta'), findsOneWidget);
    expect(leitor.lidas, isEmpty);
  });

  testWidgets('o + e o nome abrem e fecham a pasta', (tester) async {
    preferencias.ultimaPasta = '/m';
    await abrir(tester);

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    expect(find.text('clipe.mp4'), findsOneWidget);
    expect(find.byIcon(Icons.remove), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('1.mp3')).dx,
      greaterThan(tester.getTopLeft(find.text('Rock')).dx),
    );

    await tester.tap(find.text('Rock'));
    await tester.pumpAndSettle();
    expect(find.text('clipe.mp4'), findsNothing);
    expect(find.byIcon(Icons.add), findsOneWidget);
  });

  testWidgets('separador arrasta, respeita o mínimo e é lembrado', (
    tester,
  ) async {
    preferencias.ultimaPasta = '/m';
    await abrir(tester);
    final antes = esquerdaDoSeparador(tester);

    // Mouse de verdade manda muitos movimentos pequenos.
    final mouse = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('separador'))),
      kind: PointerDeviceKind.mouse,
    );
    for (var i = 0; i < 30; i++) {
      await mouse.moveBy(const Offset(5, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await mouse.up();
    await tester.pumpAndSettle();
    final depois = esquerdaDoSeparador(tester);
    expect(depois, closeTo(antes + 150, 5));

    await abrir(tester);
    expect(esquerdaDoSeparador(tester), closeTo(depois, 1));

    await tester.drag(
      find.byKey(const Key('separador')),
      const Offset(-2000, 0),
    );
    await tester.pumpAndSettle();
    expect(esquerdaDoSeparador(tester), PainelDividido.larguraMinima);
  });

  testWidgets('pasta que sumiu: oferece tentar de novo e escolher outra', (
    tester,
  ) async {
    preferencias.ultimaPasta = '/pendrive';
    await abrir(tester);
    expect(find.textContaining('"pendrive"'), findsOneWidget);
    expect(find.text('Tentar de novo'), findsOneWidget);

    await tester.tap(find.text('Escolher outra pasta'));
    await tester.pumpAndSettle();
    expect(find.text('Rock'), findsOneWidget);
  });

  testWidgets('milhares de arquivos: monta só as linhas visíveis', (
    tester,
  ) async {
    leitor.pastas['/m'] = [for (var i = 0; i < 20000; i++) 'Faixa $i.mp3'];
    preferencias.ultimaPasta = '/m';
    await abrir(tester);
    expect(
      find.byIcon(Icons.play_circle_outline).evaluate().length,
      lessThan(60),
    );
  });

  testWidgets('pastas muito fundas e janela estreita não estouram a tela', (
    tester,
  ) async {
    var caminho = '/m';
    for (var i = 0; i < 25; i++) {
      leitor.pastas[caminho] = ['p$i/'];
      caminho = '$caminho/p$i';
    }
    leitor.pastas[caminho] = ['${'nome comprido ' * 20}.mp3'];
    preferencias.ultimaPasta = '/m';
    await abrir(tester, janela: const Size(420, 1400));
    for (var i = 0; i < 25; i++) {
      await tester.tap(find.text('p$i'));
      await tester.pumpAndSettle();
    }
    expect(find.textContaining('nome comprido'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
