import 'dart:async';

import 'package:app_music/arquivos/aparelho.dart';
import 'package:app_music/arquivos/arvore_controller.dart';
import 'package:app_music/interface/aplicativo.dart';
import 'package:app_music/interface/arvore_pastas.dart';
import 'package:app_music/interface/campo_pesquisa.dart';
import 'package:app_music/interface/fila.dart';
import 'package:app_music/interface/resultados_pesquisa.dart';
import 'package:app_music/interface/seletor_pasta.dart';
import 'package:app_music/interface/visor.dart';
import 'package:app_music/organizacao/organizacao.dart';
import 'package:app_music/pesquisa/pesquisa_controller.dart';
import 'package:app_music/player/player_controller.dart';
import 'package:app_music/player/som_do_aparelho.dart';
import 'package:app_music/preferencias/preferencias.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../aparelho_falso.dart';
import '../leitor_falso.dart';
import '../organizador_falso.dart';
import '../player/motor_falso.dart';
import '../player/som_falso.dart';

void main() {
  late LeitorFalso leitor;
  late OrganizadorFalso organizador;
  late AparelhoFalso aparelho;
  late ProviderContainer c;

  setUp(() {
    leitor = LeitorFalso({
      '/m': ['Rock/', 'Samba/', 'Tempo solto.mp3'],
      '/m/Rock': ['Ao vivo/', 'Tempo Perdido.mp3'],
      '/m/Rock/Ao vivo': ['Contratempo.mp4'],
      '/m/Samba': ['Águas de Março.mp3'],
    });
    organizador = OrganizadorFalso(leitor);
    aparelho = AparelhoFalso(
      pastas: [const PastaDeMusica('/m', noCartao: false)],
    );
  });

  Future<void> abrir(
    WidgetTester tester, {
    Size janela = const Size(1200, 700),
    double letra = 1,
    bool celular = false,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = janela;
    tester.platformDispatcher.textScaleFactorTestValue = letra;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          if (celular) ...[
            aparelhoProvider.overrideWithValue(aparelho),
            somDoAparelhoProvider.overrideWithValue(SomFalso()),
          ],
          preferenciasProvider.overrideWithValue(
            PreferenciasEmMemoria()..ultimaPasta = celular ? null : '/m',
          ),
          leitorPastasProvider.overrideWithValue(leitor),
          organizadorProvider.overrideWithValue(organizador),
          seletorPastaProvider.overrideWithValue(
            (_, {required botao}) async => '/m/Samba',
          ),
          motorProvider.overrideWithValue(MotorFalso()),
          imagemProvider.overrideWithValue(
            ({required video}) => const SizedBox.expand(),
          ),
        ],
        child: const Aplicativo(),
      ),
    );
    await tester.pumpAndSettle();
    c = ProviderScope.containerOf(tester.element(find.byType(ArvorePastas)));
  }

  final campo = find.descendant(
    of: find.byType(CampoPesquisa),
    matching: find.byType(TextField),
  );

  Finder achada(String nome) => find.descendant(
    of: find.byType(ResultadosPesquisa),
    matching: find.text(nome),
  );

  Finder naArvore(String nome) =>
      find.descendant(of: find.byType(ArvorePastas), matching: find.text(nome));

  Finder naFila(String nome) =>
      find.descendant(of: find.byType(Fila), matching: find.text(nome));

  Future<void> pesquisar(WidgetTester tester, String texto) async {
    await tester.enterText(campo, texto);
    await tester.pump(esperaDaPesquisa);
    await tester.pumpAndSettle();
  }

  Future<void> tocarEm(WidgetTester tester, Finder oque) async {
    await tester.tap(oque);
    await tester.pumpAndSettle();
  }

  Future<void> menu(WidgetTester tester, Finder item, String opcao) async {
    await tester.tap(item, buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    await tocarEm(tester, find.text(opcao));
  }

  Future<void> tecla(WidgetTester tester, LogicalKeyboardKey qual) async {
    await tester.sendKeyEvent(qual);
    await tester.pumpAndSettle();
  }

  Future<void> ctrlF(WidgetTester tester) async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
  }

  bool digitando(WidgetTester tester) =>
      tester.widget<TextField>(campo).focusNode!.hasFocus;

  testWidgets('filtra enquanto a pessoa digita, com uma espera curta', (
    tester,
  ) async {
    await abrir(tester);
    await tester.enterText(campo, 'temp');
    await tester.pump(const Duration(milliseconds: 200));
    expect(naArvore('Rock'), findsOneWidget);
    expect(find.byType(ResultadosPesquisa), findsNothing);

    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();
    expect(naArvore('Rock'), findsNothing);
    expect(find.text('3 músicas encontradas'), findsOneWidget);
    expect(achada('Contratempo.mp4'), findsOneWidget);
    expect(achada('Rock › Ao vivo'), findsOneWidget);
    expect(achada('m'), findsOneWidget);

    await pesquisar(tester, 'temp perd');
    expect(find.text('1 música encontrada'), findsOneWidget);
    expect(achada('Tempo Perdido.mp3'), findsOneWidget);
    expect(achada('Tempo solto.mp3'), findsNothing);

    await pesquisar(tester, 'xyz');
    expect(find.text('Nenhuma música com "xyz" no nome'), findsOneWidget);
  });

  testWidgets('limpar volta à árvore como ela estava', (tester) async {
    await abrir(tester);
    await tocarEm(tester, naArvore('Rock'));
    expect(find.byTooltip('Limpar pesquisa'), findsNothing);
    await pesquisar(tester, 'aguas');
    expect(achada('Águas de Março.mp3'), findsOneWidget);

    await tocarEm(tester, find.byTooltip('Limpar pesquisa'));
    expect(find.byType(ResultadosPesquisa), findsNothing);
    expect(naArvore('Tempo Perdido.mp3'), findsOneWidget);
    expect(tester.widget<TextField>(campo).controller!.text, isEmpty);
    expect(digitando(tester), isTrue);
  });

  testWidgets('clicar toca, e a pesquisa continua aberta', (tester) async {
    await abrir(tester);
    await pesquisar(tester, 'perdido');
    await tocarEm(tester, achada('Tempo Perdido.mp3'));
    expect(c.read(playerProvider).atual?.nome, 'Tempo Perdido');
    expect(c.read(playerProvider).tocando, isTrue);
    expect(achada('Tempo Perdido.mp3'), findsOneWidget);
  });

  testWidgets('o menu também põe na fila', (tester) async {
    await abrir(tester);
    await pesquisar(tester, 'tempo');
    await menu(tester, achada('Tempo solto.mp3'), 'Adicionar à fila');
    await menu(tester, achada('Contratempo.mp4'), 'Adicionar à fila');
    expect(find.text('Fila (2)'), findsOneWidget);
  });

  testWidgets('ir para o local sai da pesquisa e mostra na árvore', (
    tester,
  ) async {
    await abrir(tester);
    await pesquisar(tester, 'contra');
    await menu(tester, achada('Contratempo.mp4'), 'Ir para o local');
    expect(find.byType(ResultadosPesquisa), findsNothing);
    expect(naArvore('Contratempo.mp4'), findsOneWidget);
    expect(tester.widget<TextField>(campo).controller!.text, isEmpty);
  });

  testWidgets('ir para o local a partir da fila também sai da pesquisa', (
    tester,
  ) async {
    await abrir(tester);
    await tocarEm(tester, naArvore('Tempo solto.mp3'));
    await pesquisar(tester, 'aguas');
    await menu(tester, naFila('Tempo solto'), 'Ir para o local');
    expect(naArvore('Tempo solto.mp3'), findsOneWidget);
  });

  testWidgets('música que sumiu: avisa e continua na pesquisa', (tester) async {
    await abrir(tester);
    await pesquisar(tester, 'contra');
    leitor.pastas['/m/Rock/Ao vivo'] = [];
    await menu(tester, achada('Contratempo.mp4'), 'Ir para o local');
    expect(find.textContaining('não está mais nessa pasta'), findsOneWidget);
    expect(find.byType(ResultadosPesquisa), findsOneWidget);
  });

  testWidgets('renomear pelo menu e pelo F2 atualiza a lista', (tester) async {
    await abrir(tester);
    await pesquisar(tester, 'solto');
    final nome = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );

    await menu(tester, achada('Tempo solto.mp3'), 'Renomear');
    await tester.enterText(nome, 'Bem solto');
    await tocarEm(tester, find.widgetWithText(FilledButton, 'Renomear'));
    expect(achada('Bem solto.mp3'), findsOneWidget);
    expect(achada('Tempo solto.mp3'), findsNothing);

    await tocarEm(tester, achada('Bem solto.mp3'));
    await tecla(tester, LogicalKeyboardKey.f2);
    await tester.enterText(nome, 'Solto de novo');
    await tocarEm(tester, find.widgetWithText(FilledButton, 'Renomear'));
    expect(achada('Solto de novo.mp3'), findsOneWidget);

    await tocarEm(tester, find.text('Desfazer'));
    expect(achada('Bem solto.mp3'), findsOneWidget);
  });

  testWidgets('F2 não mexe no que a pesquisa esconde', (tester) async {
    await abrir(tester);
    await tocarEm(tester, naArvore('Rock'));
    await pesquisar(tester, 'aguas');
    await tecla(tester, LogicalKeyboardKey.f2);
    expect(find.byType(AlertDialog), findsNothing);
    await tocarEm(tester, find.byTooltip('Limpar pesquisa'));
    expect(
      find.descendant(
        of: find.byType(ArvorePastas),
        matching: find.byType(TextField),
      ),
      findsNothing,
    );
  });

  testWidgets('pesquisar desiste do nome que estava sendo escrito', (
    tester,
  ) async {
    await abrir(tester);
    final nome = find.descendant(
      of: find.byType(ArvorePastas),
      matching: find.byType(TextField),
    );
    await menu(tester, naArvore('Tempo solto.mp3'), 'Renomear');
    expect(nome, findsOneWidget);
    await ctrlF(tester);
    await pesquisar(tester, 'aguas');
    await tecla(tester, LogicalKeyboardKey.escape);
    expect(naArvore('Tempo solto.mp3'), findsOneWidget);
    expect(nome, findsNothing);
    expect(organizador.pedidos, isEmpty);
  });

  testWidgets('mover para... muda a pasta escrita embaixo do nome', (
    tester,
  ) async {
    await abrir(tester);
    await pesquisar(tester, 'perdido');
    expect(achada('Rock'), findsOneWidget);
    await menu(tester, achada('Tempo Perdido.mp3'), 'Mover para...');
    expect(achada('Tempo Perdido.mp3'), findsOneWidget);
    expect(achada('Samba'), findsOneWidget);
  });

  testWidgets('Ctrl+F leva à pesquisa e Esc sai dela', (tester) async {
    await abrir(tester);
    await ctrlF(tester);
    expect(digitando(tester), isTrue);
    await pesquisar(tester, 'aguas');
    await tocarEm(tester, achada('Águas de Março.mp3'));
    expect(digitando(tester), isFalse);

    // De novo, com o texto todo selecionado, para escrever por cima.
    await ctrlF(tester);
    final texto = tester.widget<TextField>(campo).controller!;
    expect(texto.selection.textInside(texto.text), 'aguas');

    await tecla(tester, LogicalKeyboardKey.escape);
    expect(find.byType(ResultadosPesquisa), findsNothing);
    expect(naArvore('Rock'), findsOneWidget);
    expect(digitando(tester), isFalse);
  });

  testWidgets('pasta demorada: mostra que está procurando', (tester) async {
    await abrir(tester);
    final espera = leitor.esperaDasMusicas = Completer();
    await pesquisar(tester, 'aguas');
    expect(find.text('Procurando...'), findsOneWidget);
    espera.complete();
    await tester.pumpAndSettle();
    expect(achada('Águas de Março.mp3'), findsOneWidget);
  });

  testWidgets('a pesquisa continua quando a janela troca de layout', (
    tester,
  ) async {
    await abrir(tester);
    await pesquisar(tester, 'aguas');
    tester.view.physicalSize = const Size(500, 700);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(tester.widget<TextField>(campo).controller!.text, 'aguas');
    expect(achada('Águas de Março.mp3'), findsOneWidget);

    // Na janela estreita, o Ctrl+F volta da tela Tocando.
    await tocarEm(tester, find.text('Tocando'));
    expect(achada('Águas de Março.mp3'), findsNothing);
    await ctrlF(tester);
    expect(achada('Águas de Março.mp3'), findsOneWidget);
    expect(digitando(tester), isTrue);
  });

  testWidgets('uma pesquisa nova começa do topo da lista', (tester) async {
    leitor.pastas['/m'] = [for (var i = 0; i < 200; i++) 'Faixa $i.mp3'];
    await abrir(tester);
    await pesquisar(tester, 'faixa');
    await tester.drag(find.byType(ResultadosPesquisa), const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(achada('Faixa 0.mp3'), findsNothing);
    await pesquisar(tester, 'faix');
    expect(achada('Faixa 0.mp3'), findsOneWidget);
  });

  testWidgets('janela muito baixa não estoura', (tester) async {
    leitor.pastas.remove('/m/Samba');
    for (final janela in [const Size(480, 260), const Size(900, 200)]) {
      await abrir(tester, janela: janela);
      await pesquisar(tester, 'tempo');
      expect(find.textContaining('não pôde ser aberta'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: '$janela');
    }
  });

  group('no celular', () {
    const tela = Size(400, 850);

    testWidgets('tocar numa achada fecha o teclado e mostra o mini player', (
      tester,
    ) async {
      await abrir(tester, janela: tela, celular: true);
      await tocarEm(tester, campo);
      await pesquisar(tester, 'perdido');
      expect(digitando(tester), isTrue);
      await tocarEm(tester, achada('Tempo Perdido.mp3'));
      expect(digitando(tester), isFalse);
      expect(find.byTooltip('Pausar'), findsOneWidget);
    });

    testWidgets('voltar sai da pesquisa antes de minimizar', (tester) async {
      await abrir(tester, janela: tela, celular: true);
      await pesquisar(tester, 'perdido');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(naArvore('Rock'), findsOneWidget);
      expect(aparelho.minimizado, 0);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(aparelho.minimizado, 1);
    });

    testWidgets('com o cartão, diz em qual dos dois a música está', (
      tester,
    ) async {
      aparelho.pastas = [
        const PastaDeMusica('/m', noCartao: false),
        const PastaDeMusica('/sd', noCartao: true),
      ];
      leitor.pastas['/sd'] = ['Forró/', 'Tempo bom.mp3'];
      leitor.pastas['/sd/Forró'] = ['Contratempo.mp3'];
      await abrir(tester, janela: tela, celular: true);
      await pesquisar(tester, 'tempo');
      expect(achada('Celular › Rock › Ao vivo'), findsOneWidget);
      expect(achada('Cartão de memória › Forró'), findsOneWidget);
      expect(achada('Cartão de memória'), findsOneWidget);
    });

    testWidgets('cabe com o teclado aberto, em tela pequena e letra grande', (
      tester,
    ) async {
      for (final (tela, letra, teclado) in [
        (const Size(320, 480), 1.0, 220.0),
        (const Size(360, 640), 1.3, 280.0),
        (const Size(400, 850), 2.0, 330.0),
      ]) {
        await abrir(tester, janela: tela, letra: letra, celular: true);
        await pesquisar(tester, 'tempo');
        await tocarEm(tester, achada('Contratempo.mp4'));
        tester.view.viewInsets = FakeViewPadding(bottom: teclado);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$tela, letra $letra');
        tester.view.resetViewInsets();
      }
    });
  });
}
