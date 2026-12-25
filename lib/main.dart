import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'interface/aplicativo.dart';
import 'player/segundo_plano.dart';
import 'preferencias/preferencias.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Preferencias preferencias;
  try {
    preferencias = await PreferenciasGravadas.carregar();
  } catch (erro) {
    debugPrint('Não foi possível ler as preferências: $erro');
    preferencias = PreferenciasEmMemoria();
  }
  final container = ProviderContainer(
    overrides: [preferenciasProvider.overrideWithValue(preferencias)],
  );
  if (Platform.isAndroid) await _prepararCelular(container);
  runApp(
    UncontrolledProviderScope(container: container, child: const Aplicativo()),
  );
}

Future<void> _prepararCelular(ProviderContainer container) async {
  try {
    await AudioService.init(
      builder: () => container.read(segundoPlanoProvider),
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'br.familia.app_music.tocando',
        androidNotificationChannelName: 'Música tocando',
        androidNotificationIcon: 'drawable/ic_notificacao',
        // Em pausa, o serviço continua: o Android não deixaria começar outro
        // com o aplicativo fora da tela, como depois de uma ligação.
        androidStopForegroundOnPause: false,
      ),
    );
  } catch (erro) {
    debugPrint('Sem controles na notificação: $erro');
  }
}
