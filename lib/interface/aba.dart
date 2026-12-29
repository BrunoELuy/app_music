import 'package:flutter_riverpod/flutter_riverpod.dart';

enum Aba { pastas, tocando }

/// A tela aberta no layout de celular.
final abaProvider = NotifierProvider<AbaAberta, Aba>(AbaAberta.new);

class AbaAberta extends Notifier<Aba> {
  @override
  Aba build() => Aba.pastas;

  void abrir(Aba aba) => state = aba;
}
