import 'package:app_music/arquivos/acesso_controller.dart';
import 'package:app_music/arquivos/aparelho.dart';
import 'package:app_music/arquivos/arvore_controller.dart';
import 'package:app_music/preferencias/preferencias.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../aparelho_falso.dart';
import '../leitor_falso.dart';

void main() {
  const celular = PastaDeMusica('/cel', noCartao: false);
  const cartao = PastaDeMusica('/sd', noCartao: true);
  late AparelhoFalso aparelho;
  late LeitorFalso leitor;

  setUp(() {
    aparelho = AparelhoFalso(pastas: [celular]);
    leitor = LeitorFalso({
      '/cel': ['Rock/', 'solta.mp3'],
      '/cel/Rock': ['1.mp3'],
      '/sd': ['b.mp3'],
    });
  });

  Future<ProviderContainer> criar() async {
    final c = ProviderContainer.test(
      overrides: [
        aparelhoProvider.overrideWithValue(aparelho),
        preferenciasProvider.overrideWithValue(PreferenciasEmMemoria()),
        leitorPastasProvider.overrideWithValue(leitor),
      ],
    );
    c.listen(acessoProvider, (_, _) {});
    c.listen(arvoreProvider, (_, _) {});
    expect(c.read(acessoProvider), Acesso.verificando);
    await pumpEventQueue();
    return c;
  }

  List<String> raizes(ProviderContainer c) => [
    for (final r in c.read(arvoreProvider).raizes) r.nome,
  ];

  test('sem permissão, não lê nenhuma pasta', () async {
    aparelho.liberado = false;
    final c = await criar();
    expect(c.read(acessoProvider), Acesso.negado);
    expect(leitor.lidas, isEmpty);
  });

  test(
    'ao voltar da tela do sistema com a permissão, abre as músicas',
    () async {
      aparelho.liberado = false;
      final c = await criar();
      await c.read(acessoProvider.notifier).pedir();
      expect(aparelho.pedidos, 1);

      aparelho.liberado = true;
      await c.read(acessoProvider.notifier).conferir();
      expect(c.read(acessoProvider), Acesso.liberado);
      expect(raizes(c), ['Celular']);
    },
  );

  test(
    'voltar ao aplicativo mostra músicas novas e mantém o que abriu',
    () async {
      final c = await criar();
      await c.read(arvoreProvider.notifier).alternarPasta('/cel/Rock');
      leitor.pastas['/cel/Rock']!.add('copiada.mp3');

      await c.read(acessoProvider.notifier).conferir();
      expect(c.read(arvoreProvider).linhas, hasLength(4));
    },
  );

  test('o cartão aparece e some', () async {
    final c = await criar();
    aparelho.pastas = [celular, cartao];
    await c.read(acessoProvider.notifier).conferir();
    expect(raizes(c), ['Celular', 'Cartão de memória']);

    aparelho.pastas = [celular];
    await c.read(acessoProvider.notifier).conferir();
    expect(raizes(c), ['Celular']);
  });

  test('uma falha do sistema não trava na tela de abertura', () async {
    aparelho.erro = Exception('sem resposta');
    final c = await criar();
    expect(c.read(acessoProvider), Acesso.negado);

    await c.read(acessoProvider.notifier).conferir();
    expect(c.read(acessoProvider), Acesso.liberado);

    // Já liberado, uma falha passageira não esconde as músicas.
    aparelho.erro = Exception('sem resposta');
    await c.read(acessoProvider.notifier).conferir();
    expect(c.read(acessoProvider), Acesso.liberado);
  });

  test('retirar a permissão volta para a explicação', () async {
    final c = await criar();
    aparelho.liberado = false;
    await c.read(acessoProvider.notifier).conferir();
    expect(c.read(acessoProvider), Acesso.negado);
  });
}
