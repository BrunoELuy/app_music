import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../arquivos/aparelho.dart';
import '../arquivos/arvore_controller.dart';
import '../arquivos/estado_arvore.dart';
import '../player/player_controller.dart';
import 'celular/entrada_celular.dart';
import 'celular/tela_celular.dart';
import 'computador/tela_computador.dart';
import 'recado.dart';
import 'seletor_pasta.dart';

/// Abaixo desta largura, a janela do computador usa o layout de celular.
const _larguraDeComputador = 700.0;

/// Escolhe o que mostrar: um recado, o layout de computador ou o de celular.
class TelaInicial extends ConsumerWidget {
  const TelaInicial({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(aparelhoProvider) != null) return const EntradaCelular();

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
      SituacaoRaiz.pronta =>
        MediaQuery.sizeOf(context).width < _larguraDeComputador
            ? const TelaCelular()
            : const TelaComputador(),
    };
  }
}
