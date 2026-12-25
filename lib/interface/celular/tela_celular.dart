import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../arquivos/aparelho.dart';
import '../../arquivos/arvore_controller.dart';
import '../../arquivos/estado_arvore.dart';
import '../aba.dart';
import '../arvore_pastas.dart';
import '../barra_superior.dart';
import '../painel_player.dart';
import '../recado.dart';
import 'mini_player.dart';

/// Duas telas, Pastas e Tocando, com a navegação embaixo.
class TelaCelular extends ConsumerWidget {
  const TelaCelular({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final aba = ref.watch(abaProvider);
    final aparelho = ref.watch(aparelhoProvider);
    void abrir(Aba aba) => ref.read(abaProvider.notifier).abrir(aba);

    return PopScope(
      // O botão voltar nunca fecha o aplicativo, para a música não parar.
      canPop: aparelho == null,
      onPopInvokedWithResult: (saiu, _) {
        if (saiu) return;
        if (aba == Aba.tocando) {
          abrir(Aba.pastas);
        } else {
          aparelho?.minimizar();
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: IndexedStack(
            index: aba.index,
            sizing: StackFit.expand,
            children: const [_Pastas(), PainelPlayer()],
          ),
        ),
        bottomNavigationBar: NavigationBar(
          height: 64,
          selectedIndex: aba.index,
          onDestinationSelected: (i) => abrir(Aba.values[i]),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.folder_outlined),
              selectedIcon: Icon(Icons.folder),
              label: 'Pastas',
              tooltip: '',
            ),
            NavigationDestination(
              icon: Icon(Icons.play_circle_outline),
              selectedIcon: Icon(Icons.play_circle),
              label: 'Tocando',
              tooltip: '',
            ),
          ],
        ),
      ),
    );
  }
}

class _Pastas extends ConsumerWidget {
  const _Pastas();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final indisponivel = ref.watch(
      arvoreProvider.select((e) => e.situacao == SituacaoRaiz.indisponivel),
    );
    return Column(
      children: [
        const BarraSuperior(),
        const Divider(height: 1),
        Expanded(
          child: indisponivel
              ? const PastaIndisponivel()
              : const ArvorePastas(),
        ),
        const MiniPlayer(),
      ],
    );
  }
}
