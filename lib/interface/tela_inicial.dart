import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../arquivos/arvore_controller.dart';
import '../arquivos/estado_arvore.dart';
import '../player/player_controller.dart';
import 'computador/tela_computador.dart';
import 'recado.dart';
import 'seletor_pasta.dart';

/// Escolhe o que mostrar: um recado ou as músicas.
class TelaInicial extends ConsumerWidget {
  const TelaInicial({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final situacao = ref.watch(arvoreProvider.select((e) => e.situacao));
    final temFila = ref.watch(playerProvider.select((e) => e.fila.isNotEmpty));
    return switch (situacao) {
      SituacaoRaiz.nenhuma => const Scaffold(
        body: SafeArea(
          child: Recado(
            icone: Icons.library_music_outlined,
            titulo: 'Escolha a pasta onde estão as suas músicas',
            botoes: [BotaoSelecionarPasta(grande: true)],
          ),
        ),
      ),
      // Se a pasta sumir com música na fila, o player continua à mão.
      SituacaoRaiz.indisponivel when !temFila => const Scaffold(
        body: SafeArea(child: PastaIndisponivel()),
      ),
      SituacaoRaiz.indisponivel ||
      SituacaoRaiz.carregando ||
      SituacaoRaiz.pronta => const TelaComputador(),
    };
  }
}
