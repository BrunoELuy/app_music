import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../arquivos/arvore_controller.dart';
import '../arquivos/estado_arvore.dart';
import 'arvore_pastas.dart';
import 'recado.dart';

/// A árvore ou, se a pasta principal sumiu, o que fazer.
class PainelPastas extends ConsumerWidget {
  const PainelPastas({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final indisponivel = ref.watch(
      arvoreProvider.select((e) => e.situacao == SituacaoRaiz.indisponivel),
    );
    return indisponivel ? const PastaIndisponivel() : const ArvorePastas();
  }
}
