import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../arquivos/acesso_controller.dart';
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
      onResume: () => ref.read(acessoProvider.notifier).conferir(),
    );
  }

  @override
  void dispose() {
    _ciclo.dispose();
    super.dispose();
  }

  void _pedir() {
    setState(() => _pediu = true);
    ref.read(acessoProvider.notifier).pedir();
  }

  @override
  Widget build(BuildContext context) {
    final acesso = ref.watch(acessoProvider);
    if (acesso == Acesso.liberado) return const TelaCelular();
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
