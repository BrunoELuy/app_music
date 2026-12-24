import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../arquivos/arvore_controller.dart';
import '../../arquivos/estado_arvore.dart';
import '../arvore_pastas.dart';
import '../seletor_pasta.dart';

class TelaComputador extends ConsumerWidget {
  const TelaComputador({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final situacao = ref.watch(arvoreProvider.select((e) => e.situacao));
    return Scaffold(
      body: SafeArea(
        child: switch (situacao) {
          SituacaoRaiz.nenhuma => const _BoasVindas(),
          _ => const ArvorePastas(),
        },
      ),
    );
  }
}

class _BoasVindas extends StatelessWidget {
  const _BoasVindas();

  @override
  Widget build(BuildContext context) {
    return const _Recado(
      icone: Icons.library_music_outlined,
      titulo: 'Escolha a pasta onde estão as suas músicas',
      botoes: [BotaoSelecionarPasta(grande: true)],
    );
  }
}

/// Tela inteira com um aviso curto e botões grandes.
class _Recado extends StatelessWidget {
  const _Recado({
    required this.icone,
    required this.titulo,
    required this.botoes,
  });

  final IconData icone;
  final String titulo;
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
