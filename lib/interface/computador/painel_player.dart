import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../player/player_controller.dart';
import '../controles_player.dart';
import '../dica.dart';
import '../fila.dart';
import '../tela_cheia.dart';
import '../visor.dart';

/// Abaixo desta altura o painel rola em vez de espremer os controles.
const _alturaMinima = 420.0;

/// Player em cima, fila embaixo.
class PainelPlayer extends ConsumerWidget {
  const PainelPlayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cores = Theme.of(context).colorScheme;
    final nome = ref.watch(playerProvider.select((e) => e.atual?.nome));
    void telaCheia() => abrirTelaCheia(context, ref);

    return Material(
      color: cores.surfaceContainerLow,
      child: LayoutBuilder(
        builder: (context, limites) => SingleChildScrollView(
          child: SizedBox(
            height: math.max(limites.maxHeight, _alturaMinima),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: Visor(aoClicarDuasVezes: telaCheia)),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Column(
                    children: [
                      Dica(
                        texto: nome ?? '',
                        soSeCortado: true,
                        child: Text(
                          nome ?? 'Nenhuma música tocando',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      ControlesPlayer(
                        botaoTelaCheia: IconButton(
                          tooltip: 'Tela cheia',
                          iconSize: 32,
                          icon: const Icon(Icons.fullscreen),
                          onPressed: telaCheia,
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                const Expanded(child: Fila()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
