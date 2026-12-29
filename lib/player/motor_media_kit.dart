import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

import 'motor.dart';

class MotorMediaKit implements Motor {
  MotorMediaKit() {
    MediaKit.ensureInitialized();
    _player = Player();
    video = VideoController(_player);
    _avisos = [
      _player.stream.position.listen(_aoAndar),
      _player.stream.duration.listen(
        (duracao) =>
            _progresso.value = Progresso(_progresso.value.posicao, duracao),
      ),
      _player.stream.completed.listen((completou) {
        if (completou && !_abrindo) _avisarFim();
      }),
    ];
    // O media_kit vem com a capa das músicas desligada.
    _emOrdem(() => _nativo.setProperty('audio-display', 'embedded-first'));
  }

  late final Player _player;

  /// Para o widget que mostra o vídeo ou a capa.
  late final VideoController video;
  late final List<StreamSubscription<Object?>> _avisos;

  final _progresso = ValueNotifier(const Progresso());
  final _imagem = ValueNotifier(TipoImagem.nenhuma);
  final _terminou = StreamController<void>.broadcast();

  /// Número do último arquivo pedido, para desistir dos anteriores.
  int _abertura = 0;
  bool _abrindo = false;

  /// Arquivo cujo fim já foi avisado, para não avisar duas vezes.
  int? _fimAvisado;
  Future<void> _ultimoComando = Future.value();

  /// Com o aplicativo em segundo plano, a imagem fica desligada.
  bool _mostrando = true;

  /// O arquivo atual só abriu sem a imagem.
  bool _semImagem = false;

  NativePlayer get _nativo => _player.platform! as NativePlayer;

  @override
  ValueListenable<Progresso> get progresso => _progresso;

  @override
  ValueListenable<TipoImagem> get imagem => _imagem;

  @override
  Stream<void> get terminou => _terminou.stream;

  /// Um comando só começa quando o anterior termina: "pausar" logo depois de
  /// "abrir" precisa valer para o arquivo novo.
  Future<T> _emOrdem<T>(Future<T> Function() comando) {
    final resultado = _ultimoComando.then((_) => comando());
    _ultimoComando = resultado.then<void>(
      (_) {},
      onError: (Object erro) => debugPrint('Falha no player: $erro'),
    );
    return resultado;
  }

  @override
  Future<bool> abrir(
    String caminho, {
    required bool tocar,
    Duration posicao = Duration.zero,
  }) {
    final vez = ++_abertura;
    _abrindo = true;
    _imagem.value = TipoImagem.nenhuma;
    _progresso.value = const Progresso();
    return _emOrdem(() async {
      if (vez != _abertura) return false;
      try {
        Future<bool> carregar() =>
            _carregar(caminho, vez, tocar: tocar, posicao: posicao);
        await _usarImagem(true);
        if (await carregar()) return true;
        if (vez != _abertura || !_mostrando) return false;
        // Uma capa que o libmpv não sabe ler (no Android, as PNG) impede a
        // música de abrir. Sem a imagem, ela toca.
        await _usarImagem(false);
        return await carregar();
      } catch (erro) {
        debugPrint('Falha ao abrir $caminho: $erro');
        return false;
      } finally {
        if (vez == _abertura) _abrindo = false;
      }
    });
  }

  Future<void> _usarImagem(bool usar) async {
    _semImagem = !usar;
    await _nativo.setProperty('vid', usar && _mostrando ? 'auto' : 'no');
  }

  Future<bool> _carregar(
    String caminho,
    int vez, {
    required bool tocar,
    required Duration posicao,
  }) async {
    if (!await File(caminho).exists()) {
      await _player.stop();
      return false;
    }
    await _player.open(
      Media(caminho, start: posicao == Duration.zero ? null : posicao),
      play: tocar,
    );

    // Os erros que o media_kit avisa incluem defeitos pequenos, que não impedem
    // de tocar. O sinal seguro é este: se não conseguiu abrir, o libmpv volta a
    // ficar sem arquivo nenhum.
    while (vez == _abertura) {
      if (await _nativo.getProperty('idle-active') == 'yes') return false;
      // Só fica "no" quando o som e a imagem estão prontos.
      if (await _nativo.getProperty('seeking') == 'no') {
        final imagem = await _lerImagem();
        if (vez != _abertura) return false;
        _imagem.value = imagem;
        // Arquivo tão curto que terminou enquanto abria.
        if (tocar && await _nativo.getProperty('eof-reached') == 'yes') {
          scheduleMicrotask(_avisarFim);
        }
        return true;
      }
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    return false;
  }

  /// Olha o que o arquivo tem, e não o que está sendo mostrado: a imagem pode
  /// estar desligada só por enquanto.
  Future<TipoImagem> _lerImagem() async {
    if (_semImagem) return TipoImagem.nenhuma;
    final faixas = int.tryParse(await _nativo.getProperty('track-list/count'));
    for (var i = 0; i < (faixas ?? 0); i++) {
      if (await _nativo.getProperty('track-list/$i/type') != 'video') continue;
      return await _nativo.getProperty('track-list/$i/albumart') == 'yes'
          ? TipoImagem.capa
          : TipoImagem.video;
    }
    return TipoImagem.nenhuma;
  }

  void _avisarFim() {
    if (_fimAvisado == _abertura || _terminou.isClosed) return;
    _fimAvisado = _abertura;
    // A última posição avisada fica um pouco antes do fim.
    final duracao = _progresso.value.duracao;
    _progresso.value = Progresso(duracao, duracao);
    _terminou.add(null);
  }

  /// A posição chega dezenas de vezes por segundo; a tela não precisa de tanto.
  void _aoAndar(Duration posicao) {
    final antes = _progresso.value;
    final passo = (posicao - antes.posicao).inMilliseconds.abs();
    if (passo >= 200 || posicao == Duration.zero) {
      _progresso.value = Progresso(posicao, antes.duracao);
    }
  }

  @override
  Future<void> tocar() {
    _fimAvisado = null;
    return _emOrdem(_player.play);
  }

  @override
  Future<void> pausar() => _emOrdem(_player.pause);

  @override
  Future<void> parar() {
    _abertura++;
    _abrindo = false;
    _imagem.value = TipoImagem.nenhuma;
    return _emOrdem(_player.stop);
  }

  @override
  Future<void> irPara(Duration posicao) {
    _progresso.value = Progresso(posicao, _progresso.value.duracao);
    _fimAvisado = null;
    return _emOrdem(() => _player.seek(posicao));
  }

  @override
  Future<void> definirVolume(double volume) =>
      _emOrdem(() => _player.setVolume(volume));

  @override
  Future<void> mostrarImagem(bool mostrar) => _emOrdem(() async {
    if (mostrar == _mostrando) return;
    _mostrando = mostrar;
    await _usarImagem(!_semImagem);
  });

  @override
  Future<void> encerrar() async {
    _abertura++;
    for (final aviso in _avisos) {
      await aviso.cancel();
    }
    await _terminou.close();
    await _emOrdem(_player.dispose);
  }
}
