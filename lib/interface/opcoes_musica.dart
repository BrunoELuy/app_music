import 'package:flutter/material.dart';

import '../arquivos/item_arquivo.dart';
import '../player/player_controller.dart';
import 'menu.dart';

/// As opções de tocar [musica], iguais na árvore e na pesquisa.
List<OpcaoMenu> opcoesDeTocar(PlayerController player, ItemArquivo musica) => [
  OpcaoMenu(Icons.play_arrow, 'Tocar agora', () => player.tocarAgora(musica)),
  OpcaoMenu(
    Icons.playlist_play,
    'Tocar a seguir',
    () => player.tocarASeguir(musica),
  ),
  OpcaoMenu(
    Icons.playlist_add,
    'Adicionar à fila',
    () => player.adicionar([musica]),
  ),
];
