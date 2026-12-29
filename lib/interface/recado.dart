import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../arquivos/aparelho.dart';
import '../arquivos/arvore_controller.dart';
import 'seletor_pasta.dart';
import 'textos.dart';

/// Tela inteira com um aviso curto e botões grandes.
class Recado extends StatelessWidget {
  const Recado({
    super.key,
    required this.icone,
    required this.titulo,
    required this.botoes,
    this.detalhe,
  });

  final IconData icone;
  final String titulo;
  final String? detalhe;
  final List<Widget> botoes;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            children: [
              Icon(icone, size: 96, color: cores.primary),
              const SizedBox(height: 24),
              Text(
                titulo,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 26),
              ),
              if (detalhe case final detalhe?) ...[
                const SizedBox(height: 16),
                Text(
                  detalhe,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, color: cores.onSurfaceVariant),
                ),
              ],
              const SizedBox(height: 36),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 16,
                runSpacing: 16,
                children: botoes,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PastaIndisponivel extends ConsumerWidget {
  const PastaIndisponivel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estado = ref.watch(arvoreProvider);
    final raiz = estado.raizes.firstOrNull;
    return Recado(
      icone: Icons.folder_off_outlined,
      titulo: 'Não foi possível abrir a pasta "${raiz?.nome ?? ''}"',
      detalhe: '${textoFalhaNaRaiz(estado.falha)}\n\n${raiz?.caminho ?? ''}',
      botoes: [
        OutlinedButton.icon(
          onPressed: ref.read(arvoreProvider.notifier).tentarDeNovo,
          icon: const Icon(Icons.refresh, size: 32),
          label: const Text('Tentar de novo'),
          style: OutlinedButton.styleFrom(
            textStyle: const TextStyle(fontSize: 22),
            padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 24),
          ),
        ),
        if (ref.watch(aparelhoProvider) == null)
          const BotaoSelecionarPasta(
            texto: 'Escolher outra pasta',
            grande: true,
          ),
      ],
    );
  }
}
