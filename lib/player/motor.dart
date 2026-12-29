import 'package:flutter/foundation.dart';

@immutable
class Progresso {
  const Progresso([this.posicao = Duration.zero, this.duracao = Duration.zero]);

  final Duration posicao;
  final Duration duracao;

  @override
  bool operator ==(Object other) =>
      other is Progresso &&
      other.posicao == posicao &&
      other.duracao == duracao;

  @override
  int get hashCode => Object.hash(posicao, duracao);
}

enum TipoImagem { nenhuma, capa, video }

/// Quem de fato toca os arquivos, um de cada vez. A fila fica no
/// PlayerController.
abstract interface class Motor {
  ValueListenable<Progresso> get progresso;

  /// O que o arquivo aberto tem para mostrar.
  ValueListenable<TipoImagem> get imagem;

  /// Avisa quando a faixa toca até o fim.
  Stream<void> get terminou;

  /// Devolve false se o arquivo não pôde ser aberto ou se outro foi pedido
  /// antes de este abrir. Nunca lança.
  Future<bool> abrir(
    String caminho, {
    required bool tocar,
    Duration posicao = Duration.zero,
  });

  Future<void> tocar();
  Future<void> pausar();

  /// Para e solta o arquivo.
  Future<void> parar();
  Future<void> irPara(Duration posicao);

  /// De 0 a 100.
  Future<void> definirVolume(double volume);

  /// Com false, deixa de gastar bateria com a imagem e segue só com o som.
  Future<void> mostrarImagem(bool mostrar);
  Future<void> encerrar();
}
