import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../arquivos/arvore_controller.dart';
import '../arquivos/organizador.dart';
import '../player/player_controller.dart';

final organizadorProvider = Provider<Organizador>(
  (ref) => const OrganizadorDisco(),
);

final organizacaoProvider = Provider<Organizacao>(Organizacao.new);

/// Renomeia e move sem desencontrar o disco, a fila e a árvore.
class Organizacao {
  Organizacao(this._ref);

  final Ref _ref;

  /// Muda [de] para [para], que é o caminho completo novo.
  Future<ResultadoMudanca> mudar(String de, String para) async {
    final resultado = await _ref.read(organizadorProvider).mudar(de, para);
    if (resultado is Mudou) {
      _ref.read(playerProvider.notifier).trocarCaminho(de, resultado.para);
      await _ref.read(arvoreProvider.notifier).mudouDeLugar(de, resultado.para);
    }
    return resultado;
  }
}
