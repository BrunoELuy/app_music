import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../arquivos/acesso_controller.dart';
import '../../player/player_controller.dart';
import '../../player/segundo_plano.dart';
import '../aparecer_depois.dart';
import '../recado.dart';
import 'tela_celular.dart';

/// Só passa daqui com a permissão para mexer nos arquivos.
class EntradaCelular extends ConsumerStatefulWidget {
  const EntradaCelular({super.key});

  @override
  ConsumerState<EntradaCelular> createState() => _EntradaCelularState();
}

class _EntradaCelularState extends ConsumerState<EntradaCelular> {
  late final AppLifecycleListener _ciclo;
  bool _pediu = false;

  @override
  void initState() {
    super.initState();
    _ciclo = AppLifecycleListener(
      onResume: () {
        ref.read(acessoProvider.notifier).conferir();
        // Tirado dos recentes e aberto de novo, o aplicativo volta direto para
        // cá, sem passar pelo onShow.
        _mostrarImagem(true);
      },
      onHide: () => _mostrarImagem(false),
      onShow: () => _mostrarImagem(true),
    );
  }

  @override
  void dispose() {
    _ciclo.dispose();
    super.dispose();
  }

  /// Com o aplicativo escondido, um vídeo segue só com o som.
  void _mostrarImagem(bool mostrar) {
    if (ref.read(acessoProvider) != Acesso.liberado) return;
    ref.read(motorProvider).mostrarImagem(mostrar);
  }

  void _pedir() {
    setState(() => _pediu = true);
    ref.read(acessoProvider.notifier).pedir();
  }

  @override
  Widget build(BuildContext context) {
    final acesso = ref.watch(acessoProvider);
    if (acesso == Acesso.liberado) {
      ref.read(segundoPlanoProvider).ligar();
      return const TelaCelular();
    }
    return Scaffold(
      body: SafeArea(
        child: acesso == Acesso.verificando
            ? const AparecerDepois(
                child: Center(
                  child: Text('Abrindo...', style: TextStyle(fontSize: 18)),
                ),
              )
            : Recado(
                icone: Icons.library_music_outlined,
                titulo: _pediu
                    ? 'O acesso às músicas ainda não foi permitido'
                    : 'Permita o acesso às suas músicas',
                detalhe:
                    'O aplicativo precisa dele para mostrar, renomear e mover '
                    'as músicas guardadas no celular.\n\n'
                    'Na tela que vai abrir, ligue a opção de permitir o acesso '
                    'e volte para cá.',
                botoes: [
                  FilledButton(
                    onPressed: _pedir,
                    style: FilledButton.styleFrom(
                      textStyle: const TextStyle(fontSize: 22),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 36,
                        vertical: 20,
                      ),
                    ),
                    child: Text(_pediu ? 'Tentar de novo' : 'Permitir acesso'),
                  ),
                ],
              ),
      ),
    );
  }
}
