import 'dart:async';

import 'package:app_music/player/som_do_aparelho.dart';

/// Ligações e fone de mentira.
class SomFalso implements SomDoAparelho {
  /// Falso durante uma ligação.
  bool livre = true;
  int pedidos = 0;
  int soltos = 0;
  final interrupcao = StreamController<Interrupcao>.broadcast();
  final fone = StreamController<void>.broadcast();

  @override
  Future<bool> pedir() async {
    pedidos++;
    return livre;
  }

  @override
  Future<void> soltar() async => soltos++;

  @override
  Stream<Interrupcao> get interrupcoes => interrupcao.stream;

  @override
  Stream<void> get foneDesconectado => fone.stream;
}
