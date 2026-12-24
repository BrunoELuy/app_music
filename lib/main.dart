import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'interface/aplicativo.dart';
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
  runApp(
    ProviderScope(
      overrides: [preferenciasProvider.overrideWithValue(preferencias)],
      child: const Aplicativo(),
    ),
  );
}
