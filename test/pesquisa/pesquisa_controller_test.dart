import 'dart:async';

import 'package:app_music/arquivos/arvore_controller.dart';
import 'package:app_music/arquivos/estado_arvore.dart';
import 'package:app_music/pesquisa/pesquisa_controller.dart';
import 'package:app_music/preferencias/preferencias.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../leitor_falso.dart';

void main() {
  late LeitorFalso leitor;

  setUp(() {
    leitor = LeitorFalso({
      '/m': ['Rock/', 'Tempo solto.mp3'],
      '/m/Rock': ['Ao vivo/', 'Tempo Perdido.mp3'],
      '/m/Rock/Ao vivo': ['Contratempo.mp4', 'Outra.mp3'],
      '/outra': ['Tempo de lá.mp3'],
    });
  });

  // Dentro de testWidgets, o relógio só anda quando o teste manda.
  Future<ProviderContainer> abrir(WidgetTester tester) async {
    final c = ProviderContainer(
      overrides: [
        preferenciasProvider.overrideWithValue(PreferenciasEmMemoria()),
        leitorPastasProvider.overrideWithValue(leitor),
      ],
    );
    addTearDown(c.dispose);
    c.listen(pesquisaProvider, (_, _) {});
    await c.read(arvoreProvider.notifier).abrirRaiz('/m');
    return c;
  }

  List<String>? nomes(ProviderContainer c) =>
      c.read(pesquisaProvider).resultados?.map((item) => item.nome).toList();

  testWidgets('procura em todas as pastas, mesmo fechadas', (tester) async {
    final c = await abrir(tester);
    c.read(pesquisaProvider.notifier).digitar('tempo');
    await tester.pump(esperaDaPesquisa);
    expect(nomes(c), [
      'Contratempo.mp4',
      'Tempo Perdido.mp3',
      'Tempo solto.mp3',
    ]);
    expect(c.read(arvoreProvider).linhas, hasLength(2));
  });

  testWidgets('espera a pessoa parar de digitar', (tester) async {
    final c = await abrir(tester);
    final pesquisa = c.read(pesquisaProvider.notifier);
    final procurados = <String>[];
    c.listen(pesquisaProvider.select((e) => e.termo), (_, t) {
      procurados.add(t);
    });
    for (final texto in ['t', 'te', 'tem', 'temp']) {
      pesquisa.digitar(texto);
      await tester.pump(esperaDaPesquisa - const Duration(milliseconds: 1));
    }
    expect(procurados, isEmpty);
    expect(c.read(pesquisaProvider).texto, 'temp');

    await tester.pump(const Duration(milliseconds: 1));
    expect(procurados, ['temp']);
  });

  testWidgets('apagar o texto volta na hora e cancela a espera', (
    tester,
  ) async {
    final c = await abrir(tester);
    final pesquisa = c.read(pesquisaProvider.notifier)..digitar('tempo');
    await tester.pump(esperaDaPesquisa);
    pesquisa.digitar('tempo pe');
    pesquisa.digitar('');
    expect(c.read(pesquisaProvider).ativa, isFalse);
    await tester.pump(esperaDaPesquisa);
    expect(c.read(pesquisaProvider).ativa, isFalse);
  });

  testWidgets('só espaços não procuram nada', (tester) async {
    final c = await abrir(tester);
    c.read(pesquisaProvider.notifier).digitar('   ');
    await tester.pump(esperaDaPesquisa);
    expect(c.read(pesquisaProvider).ativa, isFalse);
  });

  testWidgets('lê as pastas uma vez por pesquisa, não por letra', (
    tester,
  ) async {
    final c = await abrir(tester);
    final pesquisa = c.read(pesquisaProvider.notifier);
    for (final texto in ['t', 'te', 'tempo', 'tempo pe']) {
      pesquisa.digitar(texto);
      await tester.pump(esperaDaPesquisa);
    }
    expect(leitor.musicasLidas, ['/m']);

    // Outra pesquisa confere o disco de novo.
    pesquisa.limpar();
    leitor.pastas['/m']!.add('Tempo novo.mp3');
    pesquisa.digitar('novo');
    await tester.pump(esperaDaPesquisa);
    expect(nomes(c), ['Tempo novo.mp3']);
    expect(leitor.musicasLidas, ['/m', '/m']);
  });

  testWidgets('leitura demorada: avisa que está lendo e depois mostra', (
    tester,
  ) async {
    final c = await abrir(tester);
    final espera = leitor.esperaDasMusicas = Completer();
    final pesquisa = c.read(pesquisaProvider.notifier)..digitar('tempo');
    await tester.pump(esperaDaPesquisa);
    expect(c.read(pesquisaProvider).ativa, isTrue);
    expect(nomes(c), isNull);

    // Uma letra nova no meio da espera não aparece antes da hora.
    pesquisa.digitar('tempo pe');
    espera.complete();
    await tester.pump();
    expect(c.read(pesquisaProvider).termo, 'tempo');
    expect(nomes(c), hasLength(3));
    await tester.pump(esperaDaPesquisa);
    expect(nomes(c), ['Tempo Perdido.mp3']);
  });

  testWidgets('acompanha o que muda de nome e o botão de atualizar', (
    tester,
  ) async {
    final c = await abrir(tester);
    final arvore = c.read(arvoreProvider.notifier);
    c.read(pesquisaProvider.notifier).digitar('solto');
    await tester.pump(esperaDaPesquisa);

    leitor.pastas['/m'] = ['Rock/', 'Bem solto.mp3'];
    await arvore.mudouDeLugar('/m/Tempo solto.mp3', '/m/Bem solto.mp3');
    await tester.pump();
    expect(nomes(c), ['Bem solto.mp3']);

    leitor.pastas['/m']!.add('Solto novo.mp3');
    await arvore.atualizar();
    await tester.pump();
    expect(nomes(c), ['Bem solto.mp3', 'Solto novo.mp3']);
  });

  testWidgets('abrir outra pasta limpa a pesquisa', (tester) async {
    final c = await abrir(tester);
    final pesquisa = c.read(pesquisaProvider.notifier)..digitar('tempo');
    await tester.pump(esperaDaPesquisa);
    await c.read(arvoreProvider.notifier).abrirRaiz('/outra');
    expect(c.read(pesquisaProvider).texto, isEmpty);

    pesquisa.digitar('tempo');
    await tester.pump(esperaDaPesquisa);
    expect(nomes(c), ['Tempo de lá.mp3']);
  });

  testWidgets('a leitura da pasta antiga não aparece na nova', (tester) async {
    final c = await abrir(tester);
    final espera = leitor.esperaDasMusicas = Completer();
    final pesquisa = c.read(pesquisaProvider.notifier)..digitar('tempo');
    await c.read(arvoreProvider.notifier).abrirRaiz('/outra');
    leitor.esperaDasMusicas = null;
    pesquisa.digitar('tempo');
    await tester.pump(esperaDaPesquisa);
    espera.complete();
    await tester.pump();
    expect(nomes(c), ['Tempo de lá.mp3']);
  });

  testWidgets('no celular, junta as músicas do aparelho e do cartão', (
    tester,
  ) async {
    final c = await abrir(tester);
    await c.read(arvoreProvider.notifier).abrirRaizes(const [
      PastaPrincipal('/m', nome: 'Celular'),
      PastaPrincipal('/outra', nome: 'Cartão de memória'),
    ]);
    c.read(pesquisaProvider.notifier).digitar('tempo');
    await tester.pump(esperaDaPesquisa);
    expect(nomes(c), hasLength(4));
    expect(nomes(c)!.last, 'Tempo de lá.mp3');
  });

  testWidgets('conta que uma pasta não pôde ser lida', (tester) async {
    leitor.pastas.remove('/m/Rock/Ao vivo');
    final c = await abrir(tester);
    c.read(pesquisaProvider.notifier).digitar('tempo');
    await tester.pump(esperaDaPesquisa);
    expect(c.read(pesquisaProvider).houveFalha, isTrue);
    expect(nomes(c), ['Tempo Perdido.mp3', 'Tempo solto.mp3']);
  });
}
