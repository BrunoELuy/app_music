import 'dart:async';

import 'package:app_music/arquivos/arvore_controller.dart';
import 'package:app_music/arquivos/estado_arvore.dart';
import 'package:app_music/preferencias/preferencias.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../leitor_falso.dart';

void main() {
  late LeitorFalso leitor;
  late PreferenciasEmMemoria preferencias;

  setUp(() {
    leitor = LeitorFalso({
      '/m': ['Rock/', 'Samba/', 'solta.mp3'],
      '/m/Rock': ['Ao vivo/', '1.mp3'],
      '/m/Rock/Ao vivo': ['show.mp4'],
      '/m/Samba': [],
      '/outra': ['b.mp3'],
    });
    preferencias = PreferenciasEmMemoria();
  });

  ProviderContainer criar() {
    final c = ProviderContainer.test(
      overrides: [
        preferenciasProvider.overrideWithValue(preferencias),
        leitorPastasProvider.overrideWithValue(leitor),
      ],
    );
    c.listen(arvoreProvider, (_, _) {});
    return c;
  }

  List<String> linhas(ProviderContainer c) => [
    for (final l in c.read(arvoreProvider).linhas)
      '${'  ' * l.profundidade}${switch (l) {
        LinhaItem(:final item, :final aberta) => '${item.ehPasta ? (aberta ? '- ' : '+ ') : ''}${item.nome}',
        LinhaPastaVazia() => '(vazia)',
        LinhaFalha(:final motivo) => '(${motivo.name})',
      }}',
  ];

  test('sem pasta lembrada, não lê nada', () async {
    final c = criar();
    await pumpEventQueue();
    expect(c.read(arvoreProvider).situacao, SituacaoRaiz.nenhuma);
    expect(leitor.lidas, isEmpty);
  });

  test('lê cada pasta só quando é aberta', () async {
    final c = criar();
    final arvore = c.read(arvoreProvider.notifier);
    await arvore.abrirRaiz('/m');
    expect(linhas(c), ['+ Rock', '+ Samba', 'solta.mp3']);
    expect(leitor.lidas, ['/m']);

    await arvore.alternarPasta('/m/Rock');
    await arvore.alternarPasta('/m/Samba');
    expect(linhas(c), [
      '- Rock',
      '  + Ao vivo',
      '  1.mp3',
      '- Samba',
      '  (vazia)',
      'solta.mp3',
    ]);
    expect(leitor.lidas, ['/m', '/m/Rock', '/m/Samba']);
  });

  test('fechar esconde tudo e reabrir volta como estava', () async {
    final c = criar();
    final arvore = c.read(arvoreProvider.notifier);
    await arvore.abrirRaiz('/m');
    await arvore.alternarPasta('/m/Rock');
    await arvore.alternarPasta('/m/Rock/Ao vivo');

    await arvore.alternarPasta('/m/Rock');
    expect(linhas(c), ['+ Rock', '+ Samba', 'solta.mp3']);

    await arvore.alternarPasta('/m/Rock');
    expect(linhas(c), containsAllInOrder(['- Rock', '    show.mp4']));
  });

  test('lembra a pasta e volta para ela', () async {
    await criar().read(arvoreProvider.notifier).abrirRaiz('/m');
    expect(preferencias.ultimaPasta, '/m');

    final reaberto = criar();
    expect(reaberto.read(arvoreProvider).situacao, SituacaoRaiz.carregando);
    await pumpEventQueue();
    expect(linhas(reaberto), ['+ Rock', '+ Samba', 'solta.mp3']);
  });

  test(
    'pasta lembrada que sumiu: avisa, não esquece e tenta de novo',
    () async {
      preferencias.ultimaPasta = '/pendrive';
      final c = criar();
      c.read(arvoreProvider);
      await pumpEventQueue();
      expect(c.read(arvoreProvider).situacao, SituacaoRaiz.indisponivel);
      expect(preferencias.ultimaPasta, '/pendrive');

      leitor.pastas['/pendrive'] = ['x.mp3'];
      await c.read(arvoreProvider.notifier).tentarDeNovo();
      expect(linhas(c), ['x.mp3']);
    },
  );

  test('uma pasta que não abre não substitui a lembrada', () async {
    final arvore = criar().read(arvoreProvider.notifier);
    await arvore.abrirRaiz('/m');
    await arvore.abrirRaiz('/nada');
    expect(preferencias.ultimaPasta, '/m');
  });

  test('atualizar mostra mudanças do disco e mantém pastas abertas', () async {
    final c = criar();
    final arvore = c.read(arvoreProvider.notifier);
    await arvore.abrirRaiz('/m');
    await arvore.alternarPasta('/m/Rock');
    await arvore.alternarPasta('/m/Samba');

    leitor.pastas['/m'] = ['Rock/', 'nova.mp3'];
    leitor.pastas['/m/Rock'] = ['2.mp3'];
    leitor.pastas.remove('/m/Samba');
    await arvore.atualizar();
    expect(linhas(c), ['- Rock', '  2.mp3', 'nova.mp3']);

    leitor.pastas.remove('/m');
    await arvore.atualizar();
    expect(c.read(arvoreProvider).situacao, SituacaoRaiz.indisponivel);
  });

  test('leitura atrasada da pasta anterior é descartada', () async {
    final c = criar();
    final arvore = c.read(arvoreProvider.notifier);
    leitor.esperas['/m'] = Completer();
    final lenta = arvore.abrirRaiz('/m');
    await arvore.abrirRaiz('/outra');
    leitor.esperas['/m']!.complete();
    await lenta;
    expect(linhas(c), ['b.mp3']);
    expect(preferencias.ultimaPasta, '/outra');
  });

  test('pasta que sumiu depois de listada mostra o aviso na linha', () async {
    final c = criar();
    final arvore = c.read(arvoreProvider.notifier);
    await arvore.abrirRaiz('/m');
    leitor.pastas.remove('/m/Rock');
    await arvore.alternarPasta('/m/Rock');
    expect(linhas(c), contains('  (naoExiste)'));
  });

  group('localizar', () {
    test('abre as pastas do caminho, seleciona e destaca', () async {
      final c = criar();
      final arvore = c.read(arvoreProvider.notifier);
      await arvore.abrirRaiz('/m');
      final resultado = await arvore.localizar('/m/Rock/Ao vivo/show.mp4');
      expect(resultado, ResultadoLocalizar.achou);
      expect(linhas(c), [
        '- Rock',
        '  - Ao vivo',
        '    show.mp4',
        '  1.mp3',
        '+ Samba',
        'solta.mp3',
      ]);
      final estado = c.read(arvoreProvider);
      expect(estado.selecionado, '/m/Rock/Ao vivo/show.mp4');
      expect(estado.destaque?.caminho, '/m/Rock/Ao vivo/show.mp4');
    });

    test('pedir de novo o mesmo item é um pedido novo', () async {
      final c = criar();
      final arvore = c.read(arvoreProvider.notifier);
      await arvore.abrirRaiz('/m');
      await arvore.localizar('/m/solta.mp3');
      final primeiro = c.read(arvoreProvider).destaque;
      await arvore.localizar('/m/solta.mp3');
      expect(c.read(arvoreProvider).destaque, isNot(same(primeiro)));
    });

    test('música que sumiu não abre pastas', () async {
      final c = criar();
      final arvore = c.read(arvoreProvider.notifier);
      await arvore.abrirRaiz('/m');
      final resultado = await arvore.localizar('/m/Rock/apagada.mp3');
      expect(resultado, ResultadoLocalizar.sumiu);
      expect(linhas(c), ['+ Rock', '+ Samba', 'solta.mp3']);
    });

    test('música de fora da pasta aberta', () async {
      final c = criar();
      final arvore = c.read(arvoreProvider.notifier);
      await arvore.abrirRaiz('/m');
      expect(
        await arvore.localizar('/outra/b.mp3'),
        ResultadoLocalizar.outraPasta,
      );
    });
  });

  group('item que muda de lugar', () {
    test('mover para pasta fechada não a abre', () async {
      final c = criar();
      final arvore = c.read(arvoreProvider.notifier);
      await arvore.abrirRaiz('/m');
      leitor.pastas
        ..['/m'] = ['Rock/', 'Samba/']
        ..['/m/Samba'] = ['solta.mp3'];
      await arvore.mudouDeLugar('/m/solta.mp3', '/m/Samba/solta.mp3');
      expect(linhas(c), ['+ Rock', '+ Samba']);
      await arvore.alternarPasta('/m/Samba');
      expect(linhas(c), ['+ Rock', '- Samba', '  solta.mp3']);
    });

    test('levar para fora da pasta principal só tira da árvore', () async {
      final c = criar();
      final arvore = c.read(arvoreProvider.notifier);
      await arvore.abrirRaiz('/m');
      await arvore.alternarPasta('/m/Rock');
      leitor.pastas['/m'] = ['Samba/', 'solta.mp3'];
      await arvore.mudouDeLugar('/m/Rock', '/outra/Rock');
      expect(linhas(c), ['+ Samba', 'solta.mp3']);
    });
  });

  group('com duas pastas principais', () {
    const raizes = [
      PastaPrincipal('/m', nome: 'Celular'),
      PastaPrincipal('/outra', nome: 'Cartão de memória'),
    ];

    test('cada uma é uma linha, já aberta', () async {
      final c = criar();
      await c.read(arvoreProvider.notifier).abrirRaizes(raizes);
      expect(linhas(c), [
        '- Celular',
        '  + Rock',
        '  + Samba',
        '  solta.mp3',
        '- Cartão de memória',
        '  b.mp3',
      ]);
      expect(c.read(arvoreProvider).raiz, isNull);
      // A pasta lembrada é só a do computador.
      expect(preferencias.ultimaPasta, isNull);
    });

    test('fecham e abrem como as outras', () async {
      final c = criar();
      final arvore = c.read(arvoreProvider.notifier);
      await arvore.abrirRaizes(raizes);
      await arvore.alternarPasta('/m');
      expect(linhas(c), ['+ Celular', '- Cartão de memória', '  b.mp3']);
    });

    test('ir para o local abre a pasta principal fechada', () async {
      final c = criar();
      final arvore = c.read(arvoreProvider.notifier);
      await arvore.abrirRaizes(raizes);
      await arvore.alternarPasta('/m');
      expect(
        await arvore.localizar('/m/Rock/Ao vivo/show.mp4'),
        ResultadoLocalizar.achou,
      );
      expect(linhas(c).take(5), [
        '- Celular',
        '  - Rock',
        '    - Ao vivo',
        '      show.mp4',
        '    1.mp3',
      ]);
    });

    test('uma sem leitura não esconde a outra', () async {
      final c = criar();
      final arvore = c.read(arvoreProvider.notifier);
      await arvore.abrirRaizes(raizes);
      leitor.pastas.remove('/outra');
      await arvore.atualizar();
      expect(c.read(arvoreProvider).situacao, SituacaoRaiz.pronta);
      expect(linhas(c), [
        '- Celular',
        '  + Rock',
        '  + Samba',
        '  solta.mp3',
        '- Cartão de memória',
        '  (naoExiste)',
      ]);
    });

    test('com uma só, a pasta principal não vira linha', () async {
      final c = criar();
      await c.read(arvoreProvider.notifier).abrirRaizes([raizes.first]);
      expect(linhas(c), ['+ Rock', '+ Samba', 'solta.mp3']);
    });
  });
}
