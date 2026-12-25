import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Recado curto no rodapé. Um recado novo tira o anterior da frente.
void mostrarAviso(
  ScaffoldMessengerState mensagens,
  String texto, {
  SnackBarAction? acao,
  Duration? duracao,
}) {
  final tela = MediaQuery.sizeOf(mensagens.context).width;
  mensagens
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Text(
          texto,
          // Um nome enorme não pode empurrar o aviso para fora da tela.
          maxLines: 4,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 16),
        ),
        action: acao,
        behavior: SnackBarBehavior.floating,
        // Estreito, para cobrir pouco da fila.
        width: math.min(560, tela - 32),
        // Com ação, o padrão do Flutter é ficar na tela até ser fechado.
        persist: false,
        duration: duracao ?? Duration(seconds: acao == null ? 5 : 10),
      ),
    );
}
