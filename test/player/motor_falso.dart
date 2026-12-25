import 'dart:async';

import 'package:app_music/player/motor.dart';
import 'package:flutter/foundation.dart';

/// Player de mentira: anota o que foi pedido e só anda quando o teste manda.
class MotorFalso implements Motor {
  /// Arquivos que não abrem.
  final ruins = <String>{};
  final abertos = <String>[];

  /// Enquanto houver uma espera para o arquivo, ele não termina de abrir.
  final esperas = <String, Completer<void>>{};

  String? arquivo;
  bool tocando = false;
  double volume = 100;

  final _terminou = StreamController<void>.broadcast(sync: true);

  @override
  final ValueNotifier<Progresso> progresso = ValueNotifier(const Progresso());

  @override
  final ValueNotifier<TipoImagem> imagem = ValueNotifier(TipoImagem.nenhuma);

  @override
  Stream<void> get terminou => _terminou.stream;

  void posicaoEm(int segundos) => progresso.value = Progresso(
    Duration(seconds: segundos),
    progresso.value.duracao,
  );

  void chegarAoFim() {
    tocando = false;
    _terminou.add(null);
  }

  @override
  Future<bool> abrir(
    String caminho, {
    required bool tocar,
    Duration posicao = Duration.zero,
  }) async {
    abertos.add(caminho);
    progresso.value = const Progresso();
    await esperas[caminho]?.future;
    if (ruins.contains(caminho)) {
      arquivo = null;
      return false;
    }
    arquivo = caminho;
    tocando = tocar;
    progresso.value = Progresso(posicao, const Duration(minutes: 3));
    return true;
  }

  @override
  Future<void> tocar() async => tocando = true;

  @override
  Future<void> pausar() async => tocando = false;

  @override
  Future<void> parar() async {
    arquivo = null;
    tocando = false;
  }

  @override
  Future<void> irPara(Duration posicao) async =>
      progresso.value = Progresso(posicao, progresso.value.duracao);

  @override
  Future<void> definirVolume(double volume) async => this.volume = volume;

  bool mostrando = true;

  @override
  Future<void> mostrarImagem(bool mostrar) async => mostrando = mostrar;

  @override
  Future<void> encerrar() async {}
}
