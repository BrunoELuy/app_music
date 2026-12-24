import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../arquivos/arvore_controller.dart';
import '../../arquivos/estado_arvore.dart';
import '../../preferencias/preferencias.dart';
import '../arvore_pastas.dart';
import '../seletor_pasta.dart';
import '../textos.dart';
import 'painel_dividido.dart';

class TelaComputador extends ConsumerWidget {
  const TelaComputador({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final situacao = ref.watch(arvoreProvider.select((e) => e.situacao));
    return Scaffold(
      body: SafeArea(
        child: switch (situacao) {
          SituacaoRaiz.nenhuma => const _BoasVindas(),
          SituacaoRaiz.indisponivel => const _PastaIndisponivel(),
          SituacaoRaiz.carregando ||
          SituacaoRaiz.pronta => const _TelaPrincipal(),
        },
      ),
    );
  }
}

class _TelaPrincipal extends ConsumerWidget {
  const _TelaPrincipal();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferencias = ref.read(preferenciasProvider);
    return Column(
      children: [
        const _BarraSuperior(),
        const Divider(height: 1),
        Expanded(
          child: PainelDividido(
            posicaoInicial: preferencias.posicaoSeparador ?? 0.4,
            aoSoltar: preferencias.salvarPosicaoSeparador,
            esquerda: const ArvorePastas(),
            direita: const _PainelPlayer(),
          ),
        ),
      ],
    );
  }
}

class _BarraSuperior extends ConsumerWidget {
  const _BarraSuperior();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final raiz = ref.watch(arvoreProvider.select((e) => e.raiz)) ?? '';
    final podeAtualizar = ref.watch(
      arvoreProvider.select(
        (e) => e.situacao == SituacaoRaiz.pronta && !e.atualizando,
      ),
    );
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          const Flexible(child: BotaoSelecionarPasta()),
          const SizedBox(width: 20),
          Flexible(
            child: Tooltip(
              message: raiz,
              child: Text(
                p.basename(raiz),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'Atualizar',
            iconSize: 28,
            icon: const Icon(Icons.refresh),
            onPressed: podeAtualizar
                ? ref.read(arvoreProvider.notifier).atualizar
                : null,
          ),
        ],
      ),
    );
  }
}

/// Lugar do player e da fila, que chegam na Fase 2.
class _PainelPlayer extends StatelessWidget {
  const _PainelPlayer();

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return ColoredBox(
      color: cores.surfaceContainerLow,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.music_note, size: 72, color: cores.outline),
            const SizedBox(height: 12),
            Text(
              'Nenhuma música tocando',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, color: cores.onSurfaceVariant),
            ),
          ],
        ),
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

class _PastaIndisponivel extends ConsumerWidget {
  const _PastaIndisponivel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estado = ref.watch(arvoreProvider);
    final raiz = estado.raiz ?? '';
    return _Recado(
      icone: Icons.folder_off_outlined,
      titulo: 'Não foi possível abrir a pasta "${p.basename(raiz)}"',
      detalhe: '${textoFalhaNaRaiz(estado.falha)}\n\n$raiz',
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
        const BotaoSelecionarPasta(texto: 'Escolher outra pasta', grande: true),
      ],
    );
  }
}

/// Tela inteira com um aviso curto e botões grandes.
class _Recado extends StatelessWidget {
  const _Recado({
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
