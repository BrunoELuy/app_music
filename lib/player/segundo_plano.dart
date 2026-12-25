import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'motor.dart';
import 'player_controller.dart';

final segundoPlanoProvider = Provider<SegundoPlano>(SegundoPlano.new);

/// Liga o player ao Android: tocar com a tela apagada, notificação, tela de
/// bloqueio e botões do fone.
class SegundoPlano extends BaseAudioHandler {
  SegundoPlano(this._ref);

  final Ref _ref;
  bool _ligado = false;

  /// Sem notificação: ainda não tocou.
  bool _descansando = true;

  PlayerController get _player => _ref.read(playerProvider.notifier);
  Motor get _motor => _ref.read(motorProvider);
  bool get _tocando => _ref.read(playerProvider).tocando;

  /// Só depois da permissão: antes dela, a fila gravada não abriria.
  void ligar() {
    if (_ligado) return;
    _ligado = true;
    final motor = _motor;
    motor.progresso.addListener(_aoAndar);
    _ref.onDispose(() => motor.progresso.removeListener(_aoAndar));
    _ref.listen(playerProvider, (antes, agora) {
      if (agora.tocando != (antes?.tocando ?? false)) {
        if (agora.tocando) _aoTocar();
      }
      _publicar();
    }, fireImmediately: true);
  }

  void _aoTocar() {
    _descansando = false;
    _publicar();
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
    _descansando = true;
    _publicar();
  }
}
