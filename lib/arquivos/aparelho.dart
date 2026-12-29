import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Null no computador, onde nada disto é preciso.
final aparelhoProvider = Provider<Aparelho?>(
  (ref) => Platform.isAndroid ? const AparelhoAndroid() : null,
);

/// A pessoa usa o dedo: linhas mais altas, e o toque longo no lugar do mouse.
final toqueProvider = Provider<bool>(
  (ref) => ref.watch(aparelhoProvider) != null,
);

class PastaDeMusica {
  const PastaDeMusica(this.caminho, {required this.noCartao});
  final String caminho;
  final bool noCartao;
}

/// O que é preciso pedir ao celular.
abstract interface class Aparelho {
  /// O aplicativo pode ler e mudar as músicas gravadas por outros.
  Future<bool> temAcesso();

  /// Abre a tela do sistema em que a pessoa permite o acesso.
  Future<void> pedirAcesso();

  /// A pasta Music do celular e, se houver, a do cartão de memória.
  Future<List<PastaDeMusica>> pastasDeMusica();

  /// Faz os outros players verem o que mudou nestes caminhos.
  Future<void> avisarMudanca(List<String> caminhos);

  /// Sai da frente sem fechar o aplicativo.
  Future<void> minimizar();
}

class AparelhoAndroid implements Aparelho {
  const AparelhoAndroid();

  /// O outro lado está em MainActivity.kt.
  static const _canal = MethodChannel('app_music/aparelho');

  @override
  Future<bool> temAcesso() async =>
      await _canal.invokeMethod<bool>('temAcesso') ?? false;

  @override
  Future<void> pedirAcesso() => _canal.invokeMethod('pedirAcesso');

  @override
  Future<List<PastaDeMusica>> pastasDeMusica() async {
    final pastas = await _canal.invokeListMethod<Map<Object?, Object?>>(
      'pastasDeMusica',
    );
    return [
      for (final pasta in pastas ?? const <Map<Object?, Object?>>[])
        PastaDeMusica(
          pasta['caminho']! as String,
          noCartao: pasta['cartao']! as bool,
        ),
    ];
  }

  @override
  Future<void> avisarMudanca(List<String> caminhos) =>
      _canal.invokeMethod('avisarMudanca', caminhos);

  @override
  Future<void> minimizar() => _canal.invokeMethod('minimizar');
}
