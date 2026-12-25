import 'package:app_music/arquivos/arvore_controller.dart';
import 'package:app_music/interface/aplicativo.dart';
import 'package:app_music/interface/computador/painel_dividido.dart';
import 'package:app_music/interface/dica.dart';
import 'package:app_music/interface/fila.dart';
import 'package:app_music/interface/seletor_pasta.dart';
import 'package:app_music/interface/tela_cheia.dart';
import 'package:app_music/interface/visor.dart';
import 'package:app_music/player/motor.dart';
import 'package:app_music/player/player_controller.dart';
import 'package:app_music/preferencias/preferencias.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../leitor_falso.dart';
import '../player/motor_falso.dart';

void main() {
  late MotorFalso motor;
  late bool janelaCheia;
  late LeitorFalso leitor;
  late PreferenciasEmMemoria preferencias;
  String? escolhida;

  setUp(() {
    leitor = LeitorFalso({
      '/m': ['Rock/', 'solta.mp3'],
      '/m/Rock': ['1.mp3', 'clipe.mp4'],
    });
    preferencias = PreferenciasEmMemoria();
    motor = MotorFalso();
    janelaCheia = false;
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
          seletorPastaProvider.overrideWithValue(
            (_, {required botao}) async => escolhida,
          ),
          motorProvider.overrideWithValue(motor),
          imagemProvider.overrideWithValue(
            ({required video}) => const SizedBox.expand(),
          ),
          janelaCheiaProvider.overrideWithValue(
            (cheia) async => janelaCheia = cheia,
          ),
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

  Future<void> abrirMenuEm(WidgetTester tester, Finder onde) async {
    await tester.tap(onde, buttons: kSecondaryButton);
    await tester.pumpAndSettle();
  }

  Finder comDica(String texto) =>
      find.byWidgetPredicate((w) => w is Dica && w.texto == texto);

  Finder naFila(String nome) =>
      find.descendant(of: find.byType(Fila), matching: find.text(nome));

  testWidgets('clicar numa música toca e a mostra à direita', (tester) async {
    preferencias.ultimaPasta = '/m';
    await abrir(tester);
    expect(find.text('Nenhuma música tocando'), findsOneWidget);

    await tester.tap(find.text('solta.mp3'));
    await tester.pumpAndSettle();
    expect(motor.arquivo, '/m/solta.mp3');
    expect(motor.tocando, isTrue);
    expect(naFila('solta'), findsOneWidget);
    expect(find.text('Nenhuma música tocando'), findsNothing);
    expect(find.text('3:00'), findsOneWidget);

    await tester.tap(find.byTooltip('Pausar'));
    await tester.pumpAndSettle();
    expect(motor.tocando, isFalse);
    expect(find.byTooltip('Tocar'), findsOneWidget);
  });

  Future<TestGesture> pararMouseEm(WidgetTester tester, Finder onde) async {
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: tester.getCenter(onde));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();
    return mouse;
  }

  testWidgets('a dica de uma linha não atrapalha o clique na de baixo', (
    tester,
  ) async {
    final comprido = 'nome comprido ' * 12;
    leitor.pastas['/m'] = ['${comprido}1.mp3', '${comprido}2.mp3'];
    preferencias.ultimaPasta = '/m';
    await abrir(tester);
    final linhas = find.textContaining('nome comprido');
    final deBaixo = tester.getCenter(linhas.at(1));
    final mouse = await pararMouseEm(tester, linhas.first);
    expect(linhas, findsNWidgets(3), reason: 'as duas linhas e a dica');

    await mouse.moveTo(deBaixo);
    await mouse.down(deBaixo);
    await mouse.up();
    await tester.pumpAndSettle();
    expect(motor.arquivo, '/m/${comprido}2.mp3');
  });

  testWidgets('nome que cabe inteiro não tem dica', (tester) async {
    preferencias.ultimaPasta = '/m';
    await abrir(tester);
    await pararMouseEm(tester, find.text('solta.mp3'));
    expect(find.text('solta.mp3'), findsOneWidget);
  });

  testWidgets('os botões das linhas dizem o que fazem', (tester) async {
    preferencias.ultimaPasta = '/m';
    await abrir(tester);
    final mouse = await pararMouseEm(tester, comDica('Mais opções').first);
    expect(find.text('Mais opções'), findsOneWidget);
    await mouse.moveTo(const Offset(1000, 300));
    await tester.pumpAndSettle();
    expect(find.text('Mais opções'), findsNothing);
  });

  testWidgets('menus da árvore: pasta inteira e tocar a seguir', (
    tester,
  ) async {
    preferencias.ultimaPasta = '/m';
    await abrir(tester);

    await abrirMenuEm(tester, find.text('Rock'));
    await tester.tap(find.text('Adicionar tudo à fila'));
    await tester.pumpAndSettle();
    expect(find.text('Fila (2)'), findsOneWidget);
    expect(find.text('2 músicas adicionadas à fila.'), findsOneWidget);
    expect(motor.tocando, isFalse);

    await tester.tap(comDica('Mais opções').at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tocar a seguir'));
    await tester.pumpAndSettle();
    expect(preferencias.fila, [
      '/m/Rock/1.mp3',
      '/m/solta.mp3',
      '/m/Rock/clipe.mp4',
    ]);
  });

  testWidgets('fila: arrastar muda a ordem e o X remove', (tester) async {
    preferencias
      ..ultimaPasta = '/m'
      ..fila = ['/m/a.mp3', '/m/b.mp3', '/m/c.mp3']
      ..faixaAtual = 0;
    await abrir(tester);

    final mouse = await tester.startGesture(
      tester.getCenter(naFila('a')),
      kind: PointerDeviceKind.mouse,
    );
    for (var i = 0; i < 12; i++) {
      await mouse.moveBy(const Offset(0, 10));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await mouse.up();
    await tester.pumpAndSettle();
    expect(preferencias.fila, ['/m/b.mp3', '/m/c.mp3', '/m/a.mp3']);

    await tester.tap(comDica('Remover da fila').first);
    await tester.pumpAndSettle();
    expect(preferencias.fila, ['/m/c.mp3', '/m/a.mp3']);
    expect(motor.tocando, isFalse, reason: 'arrastar não é clicar');
  });

  testWidgets('ir para o local abre a pasta e rola até a música', (
    tester,
  ) async {
    leitor.pastas['/m/Rock'] = [for (var i = 0; i < 500; i++) 'Faixa $i.mp3'];
    preferencias
      ..ultimaPasta = '/m'
      ..fila = ['/m/Rock/Faixa 400.mp3']
      ..faixaAtual = 0;
    await abrir(tester);
    expect(find.text('Faixa 400.mp3'), findsNothing);

    await abrirMenuEm(tester, naFila('Faixa 400'));
    await tester.tap(find.text('Ir para o local'));
    await tester.pumpAndSettle();
    expect(find.text('Faixa 400.mp3'), findsOneWidget);
  });

  testWidgets('ir para o local de música em outra pasta oferece abri-la', (
    tester,
  ) async {
    leitor.pastas['/outra'] = ['longe.mp3'];
    preferencias
      ..ultimaPasta = '/m'
      ..fila = ['/outra/longe.mp3']
      ..faixaAtual = 0;
    await abrir(tester);
    await abrirMenuEm(tester, naFila('longe'));
    await tester.tap(find.text('Ir para o local'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abrir essa pasta'));
    await tester.pumpAndSettle();
    expect(find.text('longe.mp3'), findsOneWidget);
  });

  testWidgets('limpar a fila e desfazer', (tester) async {
    preferencias
      ..ultimaPasta = '/m'
      ..fila = ['/m/a.mp3', '/m/b.mp3']
      ..faixaAtual = 0;
    await abrir(tester);
    await tester.tap(find.text('Limpar fila'));
    await tester.pumpAndSettle();
    expect(find.text('Nenhuma música tocando'), findsOneWidget);
    expect(find.text('Limpar fila'), findsNothing);

    await tester.tap(find.text('Desfazer'));
    await tester.pumpAndSettle();
    expect(find.text('Fila (2)'), findsOneWidget);
    expect(naFila('a'), findsOneWidget);
  });

  testWidgets('arquivo que falhou aparece marcado', (tester) async {
    motor.ruins.add('/m/solta.mp3');
    preferencias.ultimaPasta = '/m';
    await abrir(tester);
    await tester.tap(find.text('solta.mp3'));
    await tester.pumpAndSettle();
    expect(find.text('Não foi possível tocar'), findsOneWidget);
  });

  testWidgets('pasta sumiu, mas há fila: o player continua na tela', (
    tester,
  ) async {
    preferencias
      ..ultimaPasta = '/pendrive'
      ..fila = ['/m/a.mp3']
      ..faixaAtual = 0;
    await abrir(tester);
    expect(find.text('Tentar de novo'), findsOneWidget);
    expect(find.byTooltip('Tocar'), findsOneWidget);
  });

  testWidgets('tela cheia: só para vídeo, e Esc volta', (tester) async {
    preferencias
      ..ultimaPasta = '/m'
      ..fila = ['/m/clipe.mp4']
      ..faixaAtual = 0;
    await abrir(tester);
    expect(find.byTooltip('Tela cheia'), findsNothing);

    motor.imagem.value = TipoImagem.video;
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tela cheia'));
    await tester.pumpAndSettle();
    expect(janelaCheia, isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(motor.tocando, isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(janelaCheia, isFalse);
    expect(find.byType(Fila), findsOneWidget);
  });

  testWidgets('janela pequena não estoura o player', (tester) async {
    preferencias
      ..ultimaPasta = '/m'
      ..fila = ['/m/${'nome comprido ' * 20}.mp4']
      ..faixaAtual = 0;
    motor.imagem.value = TipoImagem.video;
    await abrir(tester, janela: const Size(480, 260));
    expect(tester.takeException(), isNull);
  });

  testWidgets('janela estreita usa as duas telas do celular, com o mouse', (
    tester,
  ) async {
    preferencias.ultimaPasta = '/m';
    await abrir(tester, janela: const Size(500, 700));
    expect(find.byType(PainelDividido), findsNothing);
    expect(find.text('Selecionar pasta'), findsOneWidget);

    await tester.tap(
      find.text('solta.mp3'),
      buttons: kSecondaryButton,
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tocar agora'));
    await tester.pumpAndSettle();
    expect(motor.arquivo, '/m/solta.mp3');

    await tester.tap(find.text('Tocando'));
    await tester.pumpAndSettle();
    expect(find.text('Fila (1)'), findsOneWidget);
    // Só no celular o volume é o do aparelho.
    expect(find.byType(Slider), findsNWidgets(2));

    // Alargar a janela junta as duas telas, sem parar a música.
    tester.view.physicalSize = const Size(1200, 700);
    await tester.pumpAndSettle();
    expect(find.byType(PainelDividido), findsOneWidget);
    expect(motor.tocando, isTrue);
  });
}
