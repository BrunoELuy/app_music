import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../arquivos/arvore_controller.dart';
import '../arquivos/estado_arvore.dart';
import '../pesquisa/pesquisa_controller.dart';
import 'arvore_pastas.dart';
import 'campo_pesquisa.dart';
import 'recado.dart';
import 'resultados_pesquisa.dart';

/// A pesquisa e a árvore ou, se a pasta principal sumiu, o que fazer.
class PainelPastas extends ConsumerWidget {
  const PainelPastas({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final indisponivel = ref.watch(
      arvoreProvider.select((e) => e.situacao == SituacaoRaiz.indisponivel),
    );
    if (indisponivel) return const PastaIndisponivel();

    final pesquisando = ref.watch(pesquisaProvider.select((e) => e.ativa));
    return Column(
      children: [
        const CampoPesquisa(),
        Expanded(
          // A árvore continua montada, para voltar no ponto em que estava.
          child: IndexedStack(
            index: pesquisando ? 1 : 0,
            sizing: StackFit.expand,
            children: [
              const ArvorePastas(),
              if (pesquisando) const ResultadosPesquisa(),
            ],
          ),
        ),
      ],
    );
  }
}
