import 'package:app_music/arquivos/arvore_controller.dart';
import 'package:app_music/arquivos/organizador.dart';
import 'package:app_music/interface/aplicativo.dart';
import 'package:app_music/interface/arvore_pastas.dart';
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
