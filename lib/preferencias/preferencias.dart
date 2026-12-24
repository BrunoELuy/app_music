import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Preenchido em main(), depois de carregar o que está gravado.
final preferenciasProvider = Provider<Preferencias>(
  (ref) => throw StateError('Preferências não carregadas'),
);

abstract interface class Preferencias {
  String? get ultimaPasta;
  Future<void> salvarUltimaPasta(String caminho);

  /// Parte da largura da janela ocupada pelo lado esquerdo, de 0 a 1.
  double? get posicaoSeparador;
  Future<void> salvarPosicaoSeparador(double posicao);
}

class PreferenciasGravadas implements Preferencias {
  PreferenciasGravadas._(this._gravadas);

  static const _chavePasta = 'ultima_pasta';
  static const _chaveSeparador = 'posicao_separador';

  static Future<Preferencias> carregar() async => PreferenciasGravadas._(
    await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(
        allowList: {_chavePasta, _chaveSeparador},
      ),
    ),
  );

  final SharedPreferencesWithCache _gravadas;

  @override
  String? get ultimaPasta => _gravadas.getString(_chavePasta);

  @override
  Future<void> salvarUltimaPasta(String caminho) =>
      _gravadas.setString(_chavePasta, caminho);

  @override
  double? get posicaoSeparador => _gravadas.getDouble(_chaveSeparador);

  @override
  Future<void> salvarPosicaoSeparador(double posicao) =>
      _gravadas.setDouble(_chaveSeparador, posicao);
}

/// Usada nos testes e quando o arquivo de preferências não pode ser lido: o
/// aplicativo abre normalmente, só não lembra das escolhas.
class PreferenciasEmMemoria implements Preferencias {
  PreferenciasEmMemoria({this.ultimaPasta, this.posicaoSeparador});

  @override
  String? ultimaPasta;

  @override
  double? posicaoSeparador;

  @override
  Future<void> salvarUltimaPasta(String caminho) async => ultimaPasta = caminho;

  @override
  Future<void> salvarPosicaoSeparador(double posicao) async =>
      posicaoSeparador = posicao;
}
