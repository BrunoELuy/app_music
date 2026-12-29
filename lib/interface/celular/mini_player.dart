import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../arquivos/item_arquivo.dart';
import '../../player/player_controller.dart';
import '../aba.dart';

/// Faixa atual no rodapé da tela Pastas. Tocar nele abre a tela Tocando.
class MiniPlayer extends ConsumerWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cores = Theme.of(context).colorScheme;
    final player = ref.read(playerProvider.notifier);
    final (atual, tocando, temProxima) = ref.watch(
      playerProvider.select((e) => (e.atual, e.tocando, e.proxima != null)),
    );
    if (atual == null) return const SizedBox.shrink();
    return Material(
      color: cores.primaryContainer,
      child: InkWell(
        onTap: () => ref.read(abaProvider.notifier).abrir(Aba.tocando),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ValueListenableBuilder(
              valueListenable: ref.watch(motorProvider).progresso,
              builder: (context, progresso, _) {
                final total = progresso.duracao.inMilliseconds;
                return LinearProgressIndicator(
                  minHeight: 3,
                  value: total == 0
                      ? 0
                      : (progresso.posicao.inMilliseconds / total).clamp(
                          0.0,
                          1.0,
                        ),
                );
              },
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
              child: Row(
                children: [
                  Icon(
                    atual.falhou
                        ? Icons.error_outline
                        : atual.item.tipo == TipoItem.video
                        ? Icons.movie_outlined
                        : Icons.music_note,
                    color: atual.falhou
                        ? cores.error
                        : cores.onPrimaryContainer,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          atual.nome,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: cores.onPrimaryContainer,
                          ),
                        ),
                        if (atual.falhou)
                          Text(
                            'Não foi possível tocar',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 13, color: cores.error),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: tocando ? 'Pausar' : 'Tocar',
                    iconSize: 36,
                    icon: Icon(tocando ? Icons.pause : Icons.play_arrow),
                    onPressed: player.alternar,
                  ),
                  IconButton(
                    tooltip: 'Próxima',
                    iconSize: 32,
                    icon: const Icon(Icons.skip_next),
                    onPressed: temProxima ? player.proxima : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
