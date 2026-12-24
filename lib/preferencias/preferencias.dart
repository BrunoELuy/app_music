import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Preenchido em main(), depois de carregar o que está gravado.
final preferenciasProvider = Provider<Preferencias>(
  (ref) => throw StateError('Preferências não carregadas'),
);

abstract interface class Preferencias {
  String? get ultimaPasta;
  Future<void> salvarUltimaPasta(String caminho);
}

/// Usada nos testes e quando o arquivo de preferências não pode ser lido: o
/// aplicativo abre normalmente, só não lembra das escolhas.
class PreferenciasEmMemoria implements Preferencias {
  PreferenciasEmMemoria({this.ultimaPasta});

  @override
  String? ultimaPasta;

  @override
  Future<void> salvarUltimaPasta(String caminho) async => ultimaPasta = caminho;
}
