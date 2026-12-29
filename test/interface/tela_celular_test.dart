import 'package:app_music/arquivos/aparelho.dart';
import 'package:app_music/arquivos/arvore_controller.dart';
import 'package:app_music/interface/aplicativo.dart';
import 'package:app_music/interface/arvore_pastas.dart';
import 'package:app_music/interface/celular/mini_player.dart';
import 'package:app_music/interface/fila.dart';
import 'package:app_music/interface/linhas_arvore.dart';
import 'package:app_music/interface/tela_cheia.dart';
import 'package:app_music/interface/visor.dart';
import 'package:app_music/organizacao/organizacao.dart';
import 'package:app_music/player/motor.dart';
import 'package:app_music/player/player_controller.dart';
import 'package:app_music/player/som_do_aparelho.dart';
import 'package:app_music/preferencias/preferencias.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../aparelho_falso.dart';
import '../leitor_falso.dart';
import '../organizador_falso.dart';
import '../player/motor_falso.dart';
import '../player/som_falso.dart';

void main() {
  const celular = PastaDeMusica('/cel', noCartao: false);
  const cartao = PastaDeMusica('/sd', noCartao: true);
  late AparelhoFalso aparelho;
  late LeitorFalso leitor;
  late OrganizadorFalso organizador;
  late MotorFalso motor;
  late PreferenciasEmMemoria preferencias;
  late bool deitado;

  setUp(() {
    aparelho = AparelhoFalso(pastas: [celular]);
    leitor = LeitorFalso({
      '/cel': ['Rock/', 'Samba/', 'solta.mp3'],
      '/cel/Rock': ['1.mp3', 'clipe.mp4'],
      '/cel/Samba': ['roda.mp3'],
      '/sd': ['Forro/'],
      '/sd/Forro': ['xote.mp3'],
    });
    organizador = OrganizadorFalso(leitor);
    motor = MotorFalso();
    preferencias = PreferenciasEmMemoria();
    deitado = false;
  });

  Future<void> abrir(
    WidgetTester tester, {
    Size tela = const Size(400, 850),
    double letra = 1,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = tela;
    tester.platformDispatcher.textScaleFactorTestValue = letra;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          aparelhoProvider.overrideWithValue(aparelho),
          somDoAparelhoProvider.overrideWithValue(SomFalso()),
          preferenciasProvider.overrideWithValue(preferencias),
          leitorPastasProvider.overrideWithValue(leitor),
          organizadorProvider.overrideWithValue(organizador),
          motorProvider.overrideWithValue(motor),
          imagemProvider.overrideWithValue(
            ({required video}) => const SizedBox.expand(),
          ),
          janelaCheiaProvider.overrideWithValue(
            (cheia) async => deitado = cheia,
          ),
        ],
        child: const Aplicativo(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder naArvore(String nome) =>
      find.descendant(of: find.byType(ArvorePastas), matching: find.text(nome));

  Finder noMini(Finder oque) =>
      find.descendant(of: find.byType(MiniPlayer), matching: oque);

  Future<void> tocarEm(WidgetTester tester, Finder oque) async {
    await tester.tap(oque);
    await tester.pumpAndSettle();
  }

  Future<void> menu(WidgetTester tester, String nome, String opcao) async {
    await tocarEm(
      tester,
      find.descendant(
        of: find.ancestor(
          of: naArvore(nome),
          matching: find.byType(LinhaDeItem),
        ),
        matching: find.byIcon(Icons.more_vert),
      ),
    );
    await tocarEm(tester, find.text(opcao));
  }

  Future<void> voltar(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  bool emPastas(WidgetTester tester) =>
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex ==
      0;

  testWidgets('explica a permissão antes de pedir e deixa tentar de novo', (
    tester,
  ) async {
    aparelho.liberado = false;
    await abrir(tester);
    expect(find.text('Permita o acesso às suas músicas'), findsOneWidget);
    expect(aparelho.pedidos, 0);

    await tocarEm(tester, find.text('Permitir acesso'));
    expect(aparelho.pedidos, 1);
    expect(
      find.text('O acesso às músicas ainda não foi permitido'),
      findsOneWidget,
    );

    aparelho.liberado = true;
    await tocarEm(tester, find.text('Tentar de novo'));
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(naArvore('Rock'), findsOneWidget);
  });

  testWidgets('tocar numa música continua em Pastas, com o mini player', (
    tester,
  ) async {
    await abrir(tester);
    expect(find.text('Músicas'), findsOneWidget);
    expect(noMini(find.byType(Text)), findsNothing);

    await tocarEm(tester, naArvore('solta.mp3'));
    expect(motor.arquivo, '/cel/solta.mp3');
    expect(emPastas(tester), isTrue);
    expect(noMini(find.text('solta')), findsOneWidget);

    await tocarEm(tester, noMini(find.byIcon(Icons.pause)));
    expect(motor.tocando, isFalse);
    expect(emPastas(tester), isTrue);

    await tocarEm(tester, noMini(find.text('solta')));
    expect(emPastas(tester), isFalse);
    expect(find.text('Fila (1)'), findsOneWidget);
  });

  testWidgets('o mini player avisa quando o arquivo não toca', (tester) async {
    motor.ruins.add('/cel/solta.mp3');
    await abrir(tester);
    await tocarEm(tester, naArvore('solta.mp3'));
    expect(emPastas(tester), isTrue);
    expect(noMini(find.text('Não foi possível tocar')), findsOneWidget);

    await tocarEm(tester, naArvore('Samba'));
    await tocarEm(tester, naArvore('roda.mp3'));
    expect(noMini(find.text('roda')), findsOneWidget);
    expect(noMini(find.text('Não foi possível tocar')), findsNothing);
  });

  testWidgets('o volume é o do aparelho, mas o mudo continua', (tester) async {
    await abrir(tester);
    await tocarEm(tester, naArvore('solta.mp3'));
    await tocarEm(tester, find.text('Tocando'));
    expect(find.byType(Slider), findsOneWidget, reason: 'só a posição');
    await tocarEm(tester, find.byTooltip('Mudo'));
    expect(motor.volume, 0);
  });

  testWidgets('voltar fecha o que está aberto e nunca para a música', (
    tester,
  ) async {
    await abrir(tester);
    await tocarEm(tester, naArvore('solta.mp3'));

    await tocarEm(tester, find.byIcon(Icons.more_vert).first);
    expect(find.text('Renomear'), findsOneWidget);
    await voltar(tester);
    expect(find.text('Renomear'), findsNothing);

    await tocarEm(tester, find.text('Tocando'));
    await voltar(tester);
    expect(emPastas(tester), isTrue);
    expect(aparelho.minimizado, 0);

    await voltar(tester);
    expect(aparelho.minimizado, 1);
    expect(motor.tocando, isTrue);
  });

  testWidgets('a tela cheia deita, e voltar desfaz', (tester) async {
    await abrir(tester);
    await tocarEm(tester, naArvore('Rock'));
    await tocarEm(tester, naArvore('clipe.mp4'));
    motor.imagem.value = TipoImagem.video;
    await tocarEm(tester, find.text('Tocando'));
    await tocarEm(tester, find.byTooltip('Tela cheia'));
    expect(deitado, isTrue);

    await voltar(tester);
    expect(deitado, isFalse);
    expect(motor.tocando, isTrue);
    expect(find.text('Fila (1)'), findsOneWidget);
  });

  testWidgets('renomear abre uma janela, sem a extensão para mexer', (
    tester,
  ) async {
    await abrir(tester);
    await menu(tester, 'solta.mp3', 'Renomear');
    final campo = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    expect(tester.widget<TextField>(campo).controller!.text, 'solta');

    await tester.enterText(campo, 'a?b');
    await tocarEm(tester, find.widgetWithText(FilledButton, 'Renomear'));
    expect(find.textContaining('não pode ter'), findsOneWidget);
    expect(organizador.pedidos, isEmpty);

    // O teclado do celular deixa um espaço no final.
    await tester.enterText(campo, 'Não é ilusão ');
    await tocarEm(tester, find.widgetWithText(FilledButton, 'Renomear'));
    expect(naArvore('Não é ilusão.mp3'), findsOneWidget);
    expect(aparelho.avisados, hasLength(1));

    await tocarEm(tester, find.text('Desfazer'));
    expect(naArvore('solta.mp3'), findsOneWidget);
  });

  testWidgets('mover do celular para o cartão pelo seletor', (tester) async {
    aparelho.pastas = [celular, cartao];
    await abrir(tester);
    await menu(tester, 'solta.mp3', 'Mover para...');
    expect(find.text('Já está nesta pasta'), findsOneWidget);

    await tocarEm(tester, find.byIcon(Icons.arrow_back));
    final mover = find.widgetWithText(FilledButton, 'Mover para cá');
    expect(tester.widget<FilledButton>(mover).onPressed, isNull);

    await tocarEm(tester, find.text('Cartão de memória'));
    await tocarEm(tester, find.text('Forro'));
    await tocarEm(tester, mover);
    expect(organizador.pedidos, [('/cel/solta.mp3', '/sd/Forro/solta.mp3')]);
    expect(find.textContaining('agora está em'), findsOneWidget);
  });

  testWidgets('uma pasta não aparece como destino dela mesma', (tester) async {
    await abrir(tester);
    await menu(tester, 'Rock', 'Mover para...');
    expect(find.widgetWithText(ListTile, 'Samba'), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'Rock'), findsNothing);
    await voltar(tester);
    expect(organizador.pedidos, isEmpty);
  });

  testWidgets('segurar e arrastar move; passar o dedo só rola', (tester) async {
    await abrir(tester);
    final linha = tester.getCenter(naArvore('solta.mp3'));
    final destino = tester.getCenter(naArvore('Samba'));

    await tester.dragFrom(linha, destino - linha);
    await tester.pumpAndSettle();
    expect(organizador.pedidos, isEmpty);
    expect(motor.arquivo, isNull);

    final dedo = await tester.startGesture(linha);
    await tester.pump(const Duration(milliseconds: 700));
    await dedo.moveTo(Offset.lerp(linha, destino, .5)!);
    await tester.pump();
    await dedo.moveTo(destino);
    await tester.pump();
    await dedo.up();
    await tester.pumpAndSettle();
    expect(organizador.pedidos, [('/cel/solta.mp3', '/cel/Samba/solta.mp3')]);
  });

  testWidgets('celular e cartão não podem ser renomeados nem movidos', (
    tester,
  ) async {
    aparelho.pastas = [celular, cartao];
    await abrir(tester);
    await tocarEm(tester, find.byIcon(Icons.more_vert).first);
    expect(find.text('Adicionar tudo à fila'), findsOneWidget);
    expect(find.text('Renomear'), findsNothing);
    expect(find.text('Mover para...'), findsNothing);
  });

  testWidgets('atualizar percebe um cartão colocado', (tester) async {
    await abrir(tester);
    expect(find.text('Cartão de memória'), findsNothing);
    aparelho.pastas = [celular, cartao];
    await tocarEm(tester, find.byTooltip('Atualizar'));
    expect(naArvore('Cartão de memória'), findsOneWidget);
  });

  testWidgets('ir para o local volta para Pastas', (tester) async {
    preferencias
      ..fila = ['/cel/Samba/roda.mp3']
      ..faixaAtual = 0;
    await abrir(tester);
    await tocarEm(tester, find.text('Tocando'));
    await tocarEm(
      tester,
      find.descendant(
        of: find.byType(Fila),
        matching: find.byIcon(Icons.more_vert),
      ),
    );
    await tocarEm(tester, find.text('Ir para o local'));
    expect(emPastas(tester), isTrue);
    expect(naArvore('roda.mp3'), findsOneWidget);
  });

  testWidgets('escondido, o vídeo fica só com o som', (tester) async {
    await abrir(tester);
    await tocarEm(tester, naArvore('solta.mp3'));
    void mudar(AppLifecycleState estado) =>
        tester.binding.handleAppLifecycleStateChanged(estado);

    mudar(AppLifecycleState.inactive);
    expect(motor.mostrando, isTrue);
    mudar(AppLifecycleState.hidden);
    mudar(AppLifecycleState.paused);
    expect(motor.mostrando, isFalse);
    expect(motor.tocando, isTrue);

    // Tirado dos recentes e aberto de novo.
    mudar(AppLifecycleState.detached);
    mudar(AppLifecycleState.resumed);
    expect(motor.mostrando, isTrue);
    await tester.pumpAndSettle();
  });

  testWidgets('cabe em telas pequenas e com letra grande', (tester) async {
    aparelho.pastas = [celular, cartao];
    for (final (tela, letra) in [
      (const Size(320, 480), 1.0),
      (const Size(360, 640), 1.3),
      (const Size(400, 850), 2.0),
    ]) {
      preferencias = PreferenciasEmMemoria();
      await tester.pumpWidget(const SizedBox());
      await abrir(tester, tela: tela, letra: letra);
      await tocarEm(tester, find.byType(LinhaDeItem).at(3));
      await tocarEm(tester, find.byIcon(Icons.play_circle_outline).last);
      await tocarEm(tester, find.byIcon(Icons.folder_outlined).last);
      expect(tester.takeException(), isNull, reason: '$tela, letra $letra');
    }
  });
}
