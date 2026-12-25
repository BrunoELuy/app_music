import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../arquivos/acesso_controller.dart';
import '../arquivos/aparelho.dart';
import '../arquivos/arvore_controller.dart';
import '../arquivos/estado_arvore.dart';
import 'dica.dart';
import 'seletor_pasta.dart';

/// Pasta aberta, com os botões de trocar e de atualizar. No celular a pasta é
/// sempre a de músicas.
class BarraSuperior extends ConsumerWidget {
  const BarraSuperior({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final noAparelho = ref.watch(aparelhoProvider) != null;
    final raiz = ref.watch(arvoreProvider.select((e) => e.raizes.firstOrNull));
    final podeAtualizar = ref.watch(
      arvoreProvider.select(
        (e) => e.situacao == SituacaoRaiz.pronta && !e.atualizando,
      ),
    );
    final nome = Text(
      noAparelho ? 'Músicas' : raiz?.nome ?? '',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
    );
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          if (noAparelho)
            Expanded(child: nome)
          else ...[
            const Flexible(child: BotaoSelecionarPasta()),
            const SizedBox(width: 20),
            Flexible(
              child: Dica(texto: raiz?.caminho ?? '', child: nome),
            ),
          ],
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'Atualizar',
            iconSize: 28,
            icon: const Icon(Icons.refresh),
            onPressed: !podeAtualizar
                ? null
                // No celular, um cartão pode ter entrado ou saído.
                : noAparelho
                ? ref.read(acessoProvider.notifier).conferir
                : ref.read(arvoreProvider.notifier).atualizar,
          ),
        ],
      ),
    );
  }
}
