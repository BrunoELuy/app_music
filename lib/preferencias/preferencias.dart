import 'package:flutter/foundation.dart';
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

  /// Caminhos da fila, na ordem.
  List<String> get fila;

  /// Posição da faixa atual em [fila].
  int? get faixaAtual;
  Future<void> salvarFila(List<String> caminhos, int? faixaAtual);

  /// De 0 a 100.
  double? get volume;
  Future<void> salvarVolume(double volume);
}

class PreferenciasGravadas implements Preferencias {
  PreferenciasGravadas._(this._gravadas);

  static const _chavePasta = 'ultima_pasta';
  static const _chaveSeparador = 'posicao_separador';
  static const _chaveFila = 'fila';
  static const _chaveFaixa = 'faixa_atual';
  static const _chaveVolume = 'volume';

  static Future<Preferencias> carregar() async => PreferenciasGravadas._(
    await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(
        allowList: {
          _chavePasta,
          _chaveSeparador,
          _chaveFila,
          _chaveFaixa,
          _chaveVolume,
        },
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

  @override
  List<String> get fila => _gravadas.getStringList(_chaveFila) ?? const [];

  @override
  int? get faixaAtual => _gravadas.getInt(_chaveFaixa);

  @override
  Future<void> salvarFila(List<String> caminhos, int? faixaAtual) async {
    // A fila pode ter milhares de caminhos e quase sempre só a faixa muda.
    if (!listEquals(caminhos, fila)) {
      await _gravadas.setStringList(_chaveFila, caminhos);
    }
    if (faixaAtual == null) {
      await _gravadas.remove(_chaveFaixa);
    } else {
      await _gravadas.setInt(_chaveFaixa, faixaAtual);
    }
  }

  @override
  double? get volume => _gravadas.getDouble(_chaveVolume);

  @override
  Future<void> salvarVolume(double volume) =>
      _gravadas.setDouble(_chaveVolume, volume);
}

/// Usada nos testes e quando o arquivo de preferências não pode ser lido: o
/// aplicativo abre normalmente, só não lembra das escolhas.
class PreferenciasEmMemoria implements Preferencias {
  PreferenciasEmMemoria({
    this.ultimaPasta,
    this.posicaoSeparador,
    this.fila = const [],
    this.faixaAtual,
    this.volume,
  });

  @override
  String? ultimaPasta;

  @override
  double? posicaoSeparador;

  @override
  Future<void> salvarUltimaPasta(String caminho) async => ultimaPasta = caminho;

  @override
  Future<void> salvarPosicaoSeparador(double posicao) async =>
      posicaoSeparador = posicao;

  @override
  List<String> fila;

  @override
  int? faixaAtual;

  @override
  Future<void> salvarFila(List<String> caminhos, int? faixaAtual) async {
    fila = caminhos;
    this.faixaAtual = faixaAtual;
  }

  @override
  double? volume;

  @override
  Future<void> salvarVolume(double volume) async => this.volume = volume;
}
