import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../arquivos/aparelho.dart';
import '../player/player_controller.dart';
import 'controles_player.dart';
import 'visor.dart';

/// Faz a janela ocupar o monitor inteiro ou voltar ao tamanho de antes.
final janelaCheiaProvider = Provider<Future<void> Function(bool cheia)>(
  (ref) => ref.watch(aparelhoProvider) != null
      ? _deitarCelular
      : (cheia) => cheia
            ? defaultEnterNativeFullscreen()
            : defaultExitNativeFullscreen(),
);

/// No celular, a tela cheia fica na horizontal e esconde as barras do sistema.
Future<void> _deitarCelular(bool cheia) async {
  await SystemChrome.setPreferredOrientations(
    cheia
        ? const [
            DeviceOrientation.landscapeLeft,
            DeviceOrientation.landscapeRight,
          ]
        : const [DeviceOrientation.portraitUp],
  );
  await SystemChrome.setEnabledSystemUIMode(
    cheia ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
  );
}

Future<void> abrirTelaCheia(BuildContext context, WidgetRef ref) async {
  final mudarJanela = ref.read(janelaCheiaProvider);
  // Um aviso ainda aberto ficaria em cima dos controles.
  ScaffoldMessenger.of(context).clearSnackBars();
  final fechou = Navigator.of(context).push(
    PageRouteBuilder<void>(
      pageBuilder: (_, _, _) => const _TelaCheia(),
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
    ),
  );
  await mudarJanela(true);
  await fechou;
  await mudarJanela(false);
}

class _TelaCheia extends ConsumerStatefulWidget {
  const _TelaCheia();

  @override
  ConsumerState<_TelaCheia> createState() => _TelaCheiaState();
}

class _TelaCheiaState extends ConsumerState<_TelaCheia> {
  bool _controles = true;
  Timer? _esconder;

  @override
  void initState() {
    super.initState();
    _mostrarControles();
  }

  @override
  void dispose() {
    _esconder?.cancel();
    super.dispose();
  }

  /// Os controles somem depois de uns segundos sem mexer no mouse.
  void _mostrarControles() {
    _esconder?.cancel();
    _esconder = Timer(
      const Duration(seconds: 3),
      () => setState(() => _controles = false),
    );
    if (!_controles) setState(() => _controles = true);
  }

  void _sair() => Navigator.of(context).pop();

  @override
  Widget build(BuildContext context) {
    final (nome, tocando) = ref.watch(
      playerProvider.select((e) => (e.atual?.nome ?? '', e.tocando)),
    );
    final visiveis = _controles || !tocando;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): _sair,
        const SingleActivator(LogicalKeyboardKey.space): ref
            .read(playerProvider.notifier)
            .alternar,
      },
      child: Focus(
        autofocus: true,
        child: Theme(
          data: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: Theme.of(context).colorScheme.primary,
              brightness: Brightness.dark,
            ),
          ),
          child: Scaffold(
            backgroundColor: Colors.black,
            body: MouseRegion(
              cursor: visiveis ? MouseCursor.defer : SystemMouseCursors.none,
              onHover: (_) => _mostrarControles(),
              child: Listener(
                onPointerDown: (_) => _mostrarControles(),
                child: Stack(
                  children: [
                    Positioned.fill(child: Visor(aoClicarDuasVezes: _sair)),
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: IgnorePointer(
                        ignoring: !visiveis,
                        child: AnimatedOpacity(
                          opacity: visiveis ? 1 : 0,
                          duration: const Duration(milliseconds: 200),
                          child: ColoredBox(
                            color: Colors.black54,
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                24,
                                12,
                                24,
                                16,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    nome,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 20),
                                  ),
                                  ControlesPlayer(
                                    botaoTelaCheia: IconButton(
                                      tooltip: 'Sair da tela cheia',
                                      iconSize: 32,
                                      icon: const Icon(Icons.fullscreen_exit),
                                      onPressed: _sair,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
