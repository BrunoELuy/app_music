import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'aparelho.dart';
import 'arvore_controller.dart';
import 'estado_arvore.dart';

enum Acesso { verificando, negado, liberado }

final acessoProvider = NotifierProvider<AcessoController, Acesso>(
  AcessoController.new,
);

/// Permissão para mexer nos arquivos do celular. Com ela, abre as pastas de
/// música.
class AcessoController extends Notifier<Acesso> {
  Aparelho get _aparelho => ref.read(aparelhoProvider)!;

  @override
  Acesso build() {
    Future.microtask(conferir);
    return Acesso.verificando;
  }

  /// Chamado também quando a pessoa volta ao aplicativo: ela pode ter mudado a
  /// permissão, posto um cartão ou copiado músicas.
  Future<void> conferir() async {
    try {
      final liberado = await _aparelho.temAcesso();
      if (!ref.mounted) return;
      if (!liberado) {
        state = Acesso.negado;
        return;
      }
      final pastas = await _aparelho.pastasDeMusica();
      if (!ref.mounted) return;
      state = Acesso.liberado;
      await ref.read(arvoreProvider.notifier).abrirRaizes([
        for (final pasta in pastas)
          PastaPrincipal(
            pasta.caminho,
            nome: pasta.noCartao ? 'Cartão de memória' : 'Celular',
          ),
      ]);
    } catch (erro) {
      debugPrint('Falha ao conferir o acesso aos arquivos: $erro');
      if (ref.mounted && state != Acesso.liberado) state = Acesso.negado;
    }
  }

  Future<void> pedir() async {
    try {
      await _aparelho.pedirAcesso();
    } catch (erro) {
      debugPrint('Falha ao abrir a tela de permissão: $erro');
    }
  }
}
