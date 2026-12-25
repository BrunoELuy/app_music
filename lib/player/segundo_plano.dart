import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'motor.dart';
import 'player_controller.dart';
import 'som_do_aparelho.dart';

final segundoPlanoProvider = Provider<SegundoPlano>(SegundoPlano.new);

/// Depois deste tempo em pausa, a notificação some e o celular pode descansar.
const tempoParaDesligar = Duration(minutes: 10);

/// Liga o player ao Android: tocar com a tela apagada, notificação, tela de
/// bloqueio, botões do fone e ligações.
class SegundoPlano extends BaseAudioHandler {
  SegundoPlano(this._ref);

  final Ref _ref;
  bool _ligado = false;

  /// Sem notificação: ainda não tocou ou está em pausa há muito tempo.
  bool _descansando = true;

  /// A música parou por causa de uma ligação e volta sozinha depois dela.
  bool _retomar = false;
  Timer? _descansar;

  PlayerController get _player => _ref.read(playerProvider.notifier);
  Motor get _motor => _ref.read(motorProvider);
  SomDoAparelho get _som => _ref.read(somDoAparelhoProvider);
  bool get _tocando => _ref.read(playerProvider).tocando;

  /// Só depois da permissão: antes dela, a fila gravada não abriria.
  void ligar() {
    if (_ligado) return;
    _ligado = true;
    final motor = _motor;
    motor.progresso.addListener(_aoAndar);
    final avisos = [
      _som.interrupcoes.listen(_aoInterromper),
      _som.foneDesconectado.listen((_) => pause()),
    ];
    _ref.onDispose(() {
      motor.progresso.removeListener(_aoAndar);
      _descansar?.cancel();
      for (final aviso in avisos) {
        aviso.cancel();
      }
    });
    _ref.listen(playerProvider, (antes, agora) {
      if (agora.tocando != (antes?.tocando ?? false)) {
        agora.tocando ? _aoTocar() : _aoPausar();
      }
      _publicar();
    }, fireImmediately: true);
  }

  Future<void> _aoTocar() async {
    _descansar?.cancel();
    _descansando = false;
    _retomar = false;
    // O serviço precisa estar na frente antes de pedir o som (Android 17).
    _publicar();
    bool pode;
    try {
      pode = await _som.pedir();
    } catch (erro) {
      debugPrint('Falha ao pedir o som: $erro');
      pode = true;
    }
    if (!pode) await pause();
  }

  void _aoPausar() {
    _descansar?.cancel();
    if (!_descansando) _descansar = Timer(tempoParaDesligar, stop);
  }

  Future<void> _aoInterromper(Interrupcao interrupcao) async {
    switch (interrupcao) {
      case Interrupcao.comecou:
        if (!_tocando) return;
        await pause();
        _retomar = true;
      case Interrupcao.comecouDeVez:
        await pause();
      case Interrupcao.terminou:
        if (_retomar) await play();
    }
  }

  /// O Android conta o tempo sozinho enquanto toca. Só é preciso avisar quando
  /// a posição pula ou a duração aparece.
  void _aoAndar() {
    if (_descansando) return;
    final progresso = _motor.progresso.value;
    final diferenca = progresso.posicao - playbackState.value.position;
    if (diferenca.abs() > const Duration(seconds: 1) ||
        mediaItem.value?.duration != progresso.duracao) {
      _publicar();
    }
  }

  void _publicar() {
    final estado = _ref.read(playerProvider);
    final atual = estado.atual;
    final progresso = _motor.progresso.value;
    if (atual != null) {
      final item = MediaItem(
        id: atual.item.caminho,
        title: atual.nome,
        duration: progresso.duracao,
      );
      final antes = mediaItem.value;
      if (item != antes ||
          item.title != antes?.title ||
          item.duration != antes?.duration) {
        mediaItem.add(item);
      }
    }
    playbackState.add(
      PlaybackState(
        controls: [
          MediaControl.skipToPrevious,
          estado.tocando ? MediaControl.pause : MediaControl.play,
          MediaControl.skipToNext,
        ],
        androidCompactActionIndices: const [0, 1, 2],
        systemActions: const {MediaAction.seek},
        processingState: atual == null || _descansando
            ? AudioProcessingState.idle
            : AudioProcessingState.ready,
        playing: estado.tocando,
        updatePosition: progresso.posicao,
      ),
    );
  }

  // O que chega da notificação, da tela de bloqueio e do fone

  @override
  Future<void> play() async {
    if (!_tocando) await _player.alternar();
  }

  @override
  Future<void> pause() async {
    _retomar = false;
    if (_tocando) await _player.alternar();
  }

  @override
  Future<void> skipToNext() => _player.proxima();

  @override
  Future<void> skipToPrevious() => _player.anterior();

  @override
  Future<void> seek(Duration position) => _player.irPara(position);

  /// Tira a notificação. A fila continua onde estava.
  @override
  Future<void> stop() async {
    await pause();
    _descansar?.cancel();
    _descansando = true;
    _publicar();
    await _som.soltar();
  }

  /// A pessoa tirou o aplicativo da lista de recentes. Se está tocando, a
  /// música continua.
  @override
  Future<void> onTaskRemoved() async {
    if (!_tocando) await stop();
  }
}
