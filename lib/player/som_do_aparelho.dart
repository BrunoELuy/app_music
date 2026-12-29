import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final somDoAparelhoProvider = Provider<SomDoAparelho>(
  (ref) => SomDoAparelhoAndroid(),
);

enum Interrupcao {
  /// Ligação ou alarme: a música pode voltar depois.
  comecou,

  /// Outro aplicativo começou a tocar e ficou com o som.
  comecouDeVez,
  terminou,
}

/// Divide o som do celular com as ligações e os outros aplicativos.
abstract interface class SomDoAparelho {
  /// Devolve false se agora não pode tocar, como durante uma ligação.
  Future<bool> pedir();
  Future<void> soltar();
  Stream<Interrupcao> get interrupcoes;
  Stream<void> get foneDesconectado;
}

class SomDoAparelhoAndroid implements SomDoAparelho {
  @override
  Future<bool> pedir() async {
    final sessao = await AudioSession.instance;
    if (!sessao.isConfigured) {
      await sessao.configure(const AudioSessionConfiguration.music());
    }
    return sessao.setActive(true);
  }

  @override
  Future<void> soltar() async => (await AudioSession.instance).setActive(false);

  @override
  Stream<Interrupcao> get interrupcoes async* {
    final sessao = await AudioSession.instance;
    await for (final aviso in sessao.interruptionEventStream) {
      switch (aviso.type) {
        // Um aviso curto: o próprio Android abaixa a música por um instante.
        case AudioInterruptionType.duck:
          break;
        case AudioInterruptionType.pause:
          yield aviso.begin ? Interrupcao.comecou : Interrupcao.terminou;
        case AudioInterruptionType.unknown:
          if (aviso.begin) yield Interrupcao.comecouDeVez;
      }
    }
  }

  @override
  Stream<void> get foneDesconectado async* {
    yield* (await AudioSession.instance).becomingNoisyEventStream;
  }
}
