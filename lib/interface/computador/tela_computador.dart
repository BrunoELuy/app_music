import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../arquivos/arvore_controller.dart';
import '../../arquivos/estado_arvore.dart';
import '../../preferencias/preferencias.dart';
import '../arvore_pastas.dart';
import '../barra_superior.dart';
import '../painel_player.dart';
import '../recado.dart';
import 'painel_dividido.dart';

/// Árvore à esquerda, player e fila à direita.
class TelaComputador extends ConsumerWidget {
  const TelaComputador({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferencias = ref.read(preferenciasProvider);
    final indisponivel = ref.watch(
      arvoreProvider.select((e) => e.situacao == SituacaoRaiz.indisponivel),
    );
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const BarraSuperior(),
            const Divider(height: 1),
            Expanded(
              child: PainelDividido(
                posicaoInicial: preferencias.posicaoSeparador ?? 0.4,
                aoSoltar: preferencias.salvarPosicaoSeparador,
                esquerda: indisponivel
                    ? const PastaIndisponivel()
                    : const ArvorePastas(),
                direita: const PainelPlayer(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
