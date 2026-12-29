import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../arquivos/aparelho.dart';
import '../arquivos/arvore_controller.dart';
import '../arquivos/item_arquivo.dart';
import '../pesquisa/pesquisa_controller.dart';
import 'aba.dart';
import 'avisos.dart';

/// Mostra [item] na árvore ou explica por que não dá.
Future<void> irParaLocal(
  BuildContext context,
  WidgetRef ref,
  ItemArquivo item,
) async {
  final mensagens = ScaffoldMessenger.of(context);
  final arvore = ref.read(arvoreProvider.notifier);
  final resultado = await arvore.localizar(item.caminho);
  if (!context.mounted) return;
  switch (resultado) {
    case ResultadoLocalizar.achou:
      ref.read(pesquisaProvider.notifier).limpar();
      ref.read(abaProvider.notifier).abrir(Aba.pastas);
    case ResultadoLocalizar.cancelado:
      return;
    case ResultadoLocalizar.sumiu:
      mostrarAviso(
        mensagens,
        '"${item.nome}" não está mais nessa pasta. '
        'Ela pode ter mudado de nome ou de lugar.',
      );
    case ResultadoLocalizar.outraPasta:
      final pasta = p.dirname(item.caminho);
      mostrarAviso(
        mensagens,
        'Esta música está em outra pasta: ${p.basename(pasta)}',
        // No celular, a árvore mostra sempre as pastas de música.
        acao: ref.read(aparelhoProvider) != null
            ? null
            : SnackBarAction(
                label: 'Abrir essa pasta',
                onPressed: () async {
                  await arvore.abrirRaiz(pasta);
                  await arvore.localizar(item.caminho);
                },
              ),
      );
  }
}
