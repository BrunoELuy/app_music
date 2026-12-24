import 'package:app_music/arquivos/arvore_controller.dart';
import 'package:app_music/arquivos/organizador.dart';
import 'package:app_music/interface/aplicativo.dart';
import 'package:app_music/interface/arvore_pastas.dart';
import 'package:app_music/interface/linhas_arvore.dart';
import 'package:app_music/interface/seletor_pasta.dart';
import 'package:app_music/interface/visor.dart';
import 'package:app_music/organizacao/organizacao.dart';
import 'package:app_music/player/player_controller.dart';
import 'package:app_music/preferencias/preferencias.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../leitor_falso.dart';
import '../organizador_falso.dart';
import '../player/motor_falso.dart';

/// Renomear e mover pela tela. As regras do disco são testadas em
/// `test/arquivos` e `test/organizacao`.
void main() {
  late MotorFalso motor;
  late LeitorFalso leitor;
  late OrganizadorFalso organizador;
  late PreferenciasEmMemoria preferencias;
  String? escolhida;
  String? botaoDoSeletor;

  setUp(() {
    leitor = LeitorFalso({
      '/m': ['Rock/', 'Samba/', 'solta.mp3'],
      '/m/Rock': ['Ao vivo/', '1.mp3', 'clipe.mp4'],
      '/m/Rock/Ao vivo': ['show.mp3'],
      '/m/Samba': ['roda.mp3'],
      '/fora': [],
    });
    organizador = OrganizadorFalso(leitor);
    preferencias = PreferenciasEmMemoria()..ultimaPasta = '/m';
    motor = MotorFalso();
    escolhida = null;
    botaoDoSeletor = null;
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
        overrides: [
          preferenciasProvider.overrideWithValue(preferencias),
          leitorPastasProvider.overrideWithValue(leitor),
          organizadorProvider.overrideWithValue(organizador),
          seletorPastaProvider.overrideWithValue((_, {required botao}) async {
            botaoDoSeletor = botao;
            return escolhida;
          }),
          motorProvider.overrideWithValue(motor),
          imagemProvider.overrideWithValue(
            ({required video}) => const SizedBox.expand(),
          ),
        ],
        child: const Aplicativo(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder naArvore(String nome) =>
      find.descendant(of: find.byType(ArvorePastas), matching: find.text(nome));

  Future<void> tecla(WidgetTester tester, LogicalKeyboardKey qual) async {
    await tester.sendKeyEvent(qual);
    await tester.pumpAndSettle();
  }

  Future<void> escolherNoMenu(
    WidgetTester tester,
    String item,
    String opcao,
  ) async {
    await tester.tap(naArvore(item), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text(opcao));
    await tester.pumpAndSettle();
  }

  /// Escreve e aperta Enter.
  Future<void> darNome(WidgetTester tester, String nome) async {
    await tester.enterText(find.byType(TextField), nome);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
  }

  TextField campo(WidgetTester tester) => tester.widget(find.byType(TextField));

  /// Pega [item] com o mouse e para em cima de [ponto], sem soltar.
  Future<TestGesture> arrastarAte(
    WidgetTester tester,
    String item,
    Offset ponto, {
    PointerDeviceKind kind = PointerDeviceKind.mouse,
  }) async {
    final inicio = tester.getCenter(naArvore(item));
    final mouse = await tester.startGesture(inicio, kind: kind);
    for (var i = 1; i <= 10; i++) {
      await mouse.moveTo(Offset.lerp(inicio, ponto, i / 10)!);
      await tester.pump(const Duration(milliseconds: 16));
    }
    return mouse;
  }

  Future<void> arrastarESoltar(
    WidgetTester tester,
    String item,
    Offset ponto,
  ) async {
    final mouse = await arrastarAte(tester, item, ponto);
    await mouse.up();
    await tester.pumpAndSettle();
  }

  bool destacada(WidgetTester tester, String pasta) => tester
      .widget<LinhaDeItem>(
        find.ancestor(of: naArvore(pasta), matching: find.byType(LinhaDeItem)),
      )
      .destinoDoArraste;

  Offset areaVazia(WidgetTester tester) =>
      tester.getBottomLeft(find.byType(ArvorePastas)) + const Offset(60, -60);

  group('renomear', () {
    testWidgets('F2, escrever e Enter; a extensão fica', (tester) async {
      await abrir(tester);
      await tester.tap(naArvore('solta.mp3'));
      await tester.pumpAndSettle();
      await tecla(tester, LogicalKeyboardKey.f2);

      final texto = campo(tester).controller!;
      expect(texto.text, 'solta');
      expect(texto.selection.textInside(texto.text), 'solta');
      expect(campo(tester).focusNode!.hasFocus, isTrue);
      expect(find.text('.mp3'), findsOneWidget);

      await darNome(tester, 'presa');
      expect(organizador.pedidos, [('/m/solta.mp3', '/m/presa.mp3')]);
      expect(find.byType(TextField), findsNothing);
      expect(naArvore('presa.mp3'), findsOneWidget);
      expect(naArvore('solta.mp3'), findsNothing);
      expect(
        find.text('"solta.mp3" agora se chama "presa.mp3".'),
        findsOneWidget,
      );
      expect(preferencias.fila, ['/m/presa.mp3']);
      expect(motor.tocando, isTrue);
    });

    testWidgets('Esc cancela', (tester) async {
      await abrir(tester);
      await escolherNoMenu(tester, 'solta.mp3', 'Renomear');
      await tester.enterText(find.byType(TextField), 'presa');
      await tecla(tester, LogicalKeyboardKey.escape);
      expect(find.byType(TextField), findsNothing);
      expect(naArvore('solta.mp3'), findsOneWidget);
      expect(organizador.pedidos, isEmpty);
    });

    testWidgets('clicar fora cancela', (tester) async {
      await abrir(tester);
      await escolherNoMenu(tester, 'solta.mp3', 'Renomear');
      await tester.enterText(find.byType(TextField), 'presa');
      await tester.tapAt(areaVazia(tester));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);
      expect(organizador.pedidos, isEmpty);
    });

    testWidgets('F2 sem nada selecionado não faz nada', (tester) async {
      await abrir(tester);
      await tecla(tester, LogicalKeyboardKey.f2);
      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('mesmo nome fecha a edição sem mexer no disco', (tester) async {
      await abrir(tester);
      await escolherNoMenu(tester, 'solta.mp3', 'Renomear');
      await darNome(tester, 'solta');
      expect(find.byType(TextField), findsNothing);
      expect(organizador.pedidos, isEmpty);
    });

    testWidgets('nome inválido avisa e continua editando', (tester) async {
      await abrir(tester);
      await escolherNoMenu(tester, 'solta.mp3', 'Renomear');
      for (final (nome, aviso) in [
        ('', 'Escreva um nome.'),
        ('a/b', 'não pode ter nenhum destes sinais'),
        ('con', 'O Windows não aceita esse nome'),
      ]) {
        await darNome(tester, nome);
        expect(find.textContaining(aviso), findsOneWidget, reason: nome);
        expect(find.byType(TextField), findsOneWidget, reason: nome);
        expect(campo(tester).focusNode!.hasFocus, isTrue, reason: nome);
      }
      expect(organizador.pedidos, isEmpty);

      await darNome(tester, 'agora vai');
      expect(naArvore('agora vai.mp3'), findsOneWidget);
    });

    testWidgets('pasta com ponto no nome aparece inteira', (tester) async {
      leitor.pastas['/m'] = ['Vol.1/'];
      leitor.pastas['/m/Vol.1'] = [];
      await abrir(tester);
      await escolherNoMenu(tester, 'Vol.1', 'Renomear');
      expect(campo(tester).controller!.text, 'Vol.1');
      await darNome(tester, 'Vol.2');
      expect(naArvore('Vol.2'), findsOneWidget);
    });

    testWidgets('pasta leva junto a fila', (tester) async {
      preferencias
        ..fila = ['/m/Rock/1.mp3', '/m/solta.mp3']
        ..faixaAtual = 0;
      await abrir(tester);
      await escolherNoMenu(tester, 'Rock', 'Renomear');
      await darNome(tester, 'Antigas');
      expect(preferencias.fila.first, contains('Antigas'));
      expect(preferencias.fila.last, '/m/solta.mp3');
    });

    testWidgets('clicar no campo não toca a música', (tester) async {
      await abrir(tester);
      await escolherNoMenu(tester, 'solta.mp3', 'Renomear');
      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);
      expect(motor.abertos, isEmpty);
    });
  });

  group('nome repetido', () {
    setUp(() => leitor.pastas['/m/Samba']!.add('solta.mp3'));

    testWidgets('manter os dois usa outro nome', (tester) async {
      await abrir(tester);
      await arrastarESoltar(
        tester,
        'solta.mp3',
        tester.getCenter(naArvore('Samba')),
      );
      expect(find.text('Já existe "solta.mp3" nesta pasta'), findsOneWidget);
      expect(find.textContaining('"solta (2).mp3"'), findsOneWidget);

      await tester.tap(find.text('Manter os dois'));
      await tester.pumpAndSettle();
      expect(leitor.pastas['/m/Samba'], [
        'roda.mp3',
        'solta.mp3',
        'solta (2).mp3',
      ]);
      expect(
        find.text(
          '"solta.mp3" agora está em "Samba" e se chama "solta (2).mp3".',
        ),
        findsOneWidget,
      );
    });

    testWidgets('cancelar deixa tudo como estava', (tester) async {
      await abrir(tester);
      await arrastarESoltar(
        tester,
        'solta.mp3',
        tester.getCenter(naArvore('Samba')),
      );
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(organizador.pedidos, hasLength(1));
      expect(leitor.pastas['/m'], contains('solta.mp3'));
      expect(leitor.pastas['/m/Samba'], ['roda.mp3', 'solta.mp3']);
      expect(find.text('Desfazer'), findsNothing);
    });

    testWidgets('F2 não vale com a pergunta aberta', (tester) async {
      await abrir(tester);
      await arrastarESoltar(
        tester,
        'solta.mp3',
        tester.getCenter(naArvore('Samba')),
      );
      await tecla(tester, LogicalKeyboardKey.f2);
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Manter os dois'), findsOneWidget);
    });
  });

  group('desfazer', () {
    testWidgets('volta o nome', (tester) async {
      await abrir(tester);
      await escolherNoMenu(tester, 'solta.mp3', 'Renomear');
      await darNome(tester, 'presa');
      await tester.tap(find.text('Desfazer'));
      await tester.pumpAndSettle();
      expect(naArvore('solta.mp3'), findsOneWidget);
      expect(naArvore('presa.mp3'), findsNothing);
      expect(
        find.text('Desfeito: "solta.mp3" voltou ao que era.'),
        findsOneWidget,
      );
      expect(find.text('Desfazer'), findsNothing);
    });

    testWidgets('volta para a pasta de antes, com a fila', (tester) async {
      preferencias
        ..fila = ['/m/solta.mp3']
        ..faixaAtual = 0;
      await abrir(tester);
      await arrastarESoltar(
        tester,
        'solta.mp3',
        tester.getCenter(naArvore('Samba')),
      );
      expect(preferencias.fila, ['/m/Samba/solta.mp3']);
      await tester.tap(find.text('Desfazer'));
      await tester.pumpAndSettle();
      expect(preferencias.fila, ['/m/solta.mp3']);
      expect(leitor.pastas['/m'], contains('solta.mp3'));
    });

    testWidgets('lugar antigo ocupado: explica e não substitui', (
      tester,
    ) async {
      await abrir(tester);
      await escolherNoMenu(tester, 'solta.mp3', 'Renomear');
      await darNome(tester, 'presa');
      leitor.pastas['/m']!.add('solta.mp3');
      await tester.tap(find.text('Desfazer'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('já existe outro "solta.mp3"'),
        findsOneWidget,
      );
      expect(leitor.pastas['/m'], containsAll(['presa.mp3', 'solta.mp3']));
    });

    testWidgets('sem Desfazer quando sobrou algo no lugar antigo', (
      tester,
    ) async {
      organizador.resposta = const Mudou(
        '/m/Samba/solta.mp3',
        sobrouOriginal: true,
      );
      await abrir(tester);
      await arrastarESoltar(
        tester,
        'solta.mp3',
        tester.getCenter(naArvore('Samba')),
      );
      expect(find.textContaining('Nada se perdeu'), findsOneWidget);
      expect(find.text('Desfazer'), findsNothing);
    });
  });

  group('mover para...', () {
    testWidgets('leva para a pasta escolhida, mesmo fora da principal', (
      tester,
    ) async {
      escolhida = '/fora';
      await abrir(tester);
      await escolherNoMenu(tester, 'Rock', 'Mover para...');
      expect(botaoDoSeletor, 'Mover para cá');
      expect(organizador.pedidos, [('/m/Rock', '/fora/Rock')]);
      expect(naArvore('Rock'), findsNothing);
      expect(find.text('"Rock" agora está em "fora".'), findsOneWidget);
    });

    testWidgets('cancelar a janela não muda nada', (tester) async {
      await abrir(tester);
      await escolherNoMenu(tester, 'Rock', 'Mover para...');
      expect(organizador.pedidos, isEmpty);
    });

    testWidgets('escolher a pasta onde já está só avisa', (tester) async {
      escolhida = '/m';
      await abrir(tester);
      await escolherNoMenu(tester, 'solta.mp3', 'Mover para...');
      expect(organizador.pedidos, isEmpty);
      expect(find.text('"solta.mp3" já está nessa pasta.'), findsOneWidget);
    });

    testWidgets('recusa do disco vira explicação', (tester) async {
      escolhida = '/m/Rock/Ao vivo';
      organizador.resposta = const NaoMudou(MotivoMudanca.dentroDeSi);
      await abrir(tester);
      await escolherNoMenu(tester, 'Rock', 'Mover para...');
      expect(
        find.text('Uma pasta não pode ir para dentro dela mesma.'),
        findsOneWidget,
      );
      expect(naArvore('Rock'), findsOneWidget);
    });

    testWidgets('demorando, avisa que está movendo', (tester) async {
      escolhida = '/fora';
      organizador.demora = const Duration(seconds: 3);
      await abrir(tester);
      await escolherNoMenu(tester, 'solta.mp3', 'Mover para...');
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.textContaining('Movendo...'), findsOneWidget);

      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.textContaining('Movendo...'), findsNothing);
      expect(find.text('"solta.mp3" agora está em "fora".'), findsOneWidget);
    });
  });

  group('arrastar', () {
    testWidgets('destaca a pasta e move para ela', (tester) async {
      await abrir(tester);
      final mouse = await arrastarAte(
        tester,
        'solta.mp3',
        tester.getCenter(naArvore('Samba')),
      );
      expect(destacada(tester, 'Samba'), isTrue);
      expect(destacada(tester, 'Rock'), isFalse);
      expect(find.text('solta.mp3'), findsNWidgets(2), reason: 'a etiqueta');

      await mouse.up();
      await tester.pumpAndSettle();
      expect(organizador.pedidos, [('/m/solta.mp3', '/m/Samba/solta.mp3')]);
      expect(destacada(tester, 'Samba'), isFalse);
      expect(motor.abertos, isEmpty, reason: 'arrastar não é clicar');
    });

    testWidgets('em cima de outra música: vai para a pasta dela', (
      tester,
    ) async {
      await abrir(tester);
      await tester.tap(naArvore('Rock'));
      await tester.pumpAndSettle();
      final mouse = await arrastarAte(
        tester,
        'solta.mp3',
        tester.getCenter(naArvore('1.mp3')),
      );
      expect(destacada(tester, 'Rock'), isTrue);
      await mouse.up();
      await tester.pumpAndSettle();
      expect(organizador.pedidos, [('/m/solta.mp3', '/m/Rock/solta.mp3')]);
      expect(naArvore('solta.mp3'), findsOneWidget);
    });

    testWidgets('na área vazia: vai para a pasta principal', (tester) async {
      await abrir(tester);
      await tester.tap(naArvore('Rock'));
      await tester.pumpAndSettle();
      await arrastarESoltar(tester, '1.mp3', areaVazia(tester));
      expect(organizador.pedidos, [('/m/Rock/1.mp3', '/m/1.mp3')]);
    });

    testWidgets('parar em cima de uma pasta fechada a abre', (tester) async {
      await abrir(tester);
      final mouse = await arrastarAte(
        tester,
        'solta.mp3',
        tester.getCenter(naArvore('Rock')),
      );
      expect(naArvore('Ao vivo'), findsNothing);
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pump();
      expect(naArvore('Ao vivo'), findsOneWidget);

      await mouse.moveTo(tester.getCenter(naArvore('Ao vivo')));
      await tester.pump();
      await mouse.up();
      await tester.pumpAndSettle();
      expect(organizador.pedidos, [
        ('/m/solta.mp3', '/m/Rock/Ao vivo/solta.mp3'),
      ]);
    });

    testWidgets('passar por cima sem parar não abre', (tester) async {
      await abrir(tester);
      final mouse = await arrastarAte(
        tester,
        'solta.mp3',
        tester.getCenter(naArvore('Rock')),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await mouse.moveTo(tester.getCenter(naArvore('Samba')));
      await tester.pump(const Duration(milliseconds: 500));
      expect(naArvore('Ao vivo'), findsNothing);
      await mouse.up();
      await tester.pumpAndSettle();
    });

    testWidgets('pasta não entra nela mesma nem numa subpasta sua', (
      tester,
    ) async {
      await abrir(tester);
      await tester.tap(naArvore('Rock'));
      await tester.pumpAndSettle();
      for (final alvo in ['Ao vivo', '1.mp3']) {
        final mouse = await arrastarAte(
          tester,
          'Rock',
          tester.getCenter(naArvore(alvo)),
        );
        expect(destacada(tester, 'Rock'), isFalse);
        expect(destacada(tester, 'Ao vivo'), isFalse);
        await mouse.up();
        await tester.pumpAndSettle();
      }
      expect(organizador.pedidos, isEmpty);
    });

    testWidgets('soltar na mesma pasta não faz nada', (tester) async {
      await abrir(tester);
      await arrastarESoltar(tester, 'solta.mp3', areaVazia(tester));
      expect(organizador.pedidos, isEmpty);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('soltar fora da árvore não faz nada', (tester) async {
      await abrir(tester);
      await tester.tap(naArvore('Rock'));
      await tester.pumpAndSettle();
      await arrastarESoltar(tester, '1.mp3', const Offset(1000, 300));
      expect(organizador.pedidos, isEmpty);
      expect(destacada(tester, 'Rock'), isFalse);
    });

    testWidgets('na borda, a lista rola sozinha', (tester) async {
      leitor.pastas['/m'] = [
        for (var i = 0; i < 100; i++) 'Pasta $i/',
        'z.mp3',
      ];
      for (var i = 0; i < 100; i++) {
        leitor.pastas['/m/Pasta $i'] = [];
      }
      await abrir(tester);
      final arvore = tester.getRect(find.byType(ArvorePastas));
      final mouse = await arrastarAte(
        tester,
        'Pasta 1',
        Offset(arvore.left + 80, arvore.bottom - 10),
      );
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(naArvore('Pasta 0'), findsNothing);
      await mouse.moveTo(arvore.center);
      await tester.pump();
      await mouse.up();
      await tester.pumpAndSettle();
      expect(organizador.pedidos, hasLength(1));
    });

    testWidgets('com o dedo, rola em vez de arrastar', (tester) async {
      await abrir(tester);
      final dedo = await arrastarAte(
        tester,
        'solta.mp3',
        tester.getCenter(naArvore('Samba')),
        kind: PointerDeviceKind.touch,
      );
      expect(destacada(tester, 'Samba'), isFalse);
      await dedo.up();
      await tester.pumpAndSettle();
      expect(organizador.pedidos, isEmpty);
    });
  });

  testWidgets('janela pequena: renomear e avisar não estouram', (tester) async {
    final nome = '${'nome comprido ' * 12}fim';
    leitor.pastas['/m'] = ['$nome.mp3'];
    await abrir(tester, janela: const Size(480, 300));
    await escolherNoMenu(tester, '$nome.mp3', 'Renomear');
    expect(tester.takeException(), isNull);
    await darNome(tester, '$nome 2');
    expect(naArvore('$nome 2.mp3'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
