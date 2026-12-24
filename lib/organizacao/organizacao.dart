import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../arquivos/arvore_controller.dart';
import '../arquivos/organizador.dart';
import '../player/player_controller.dart';

final organizadorProvider = Provider<Organizador>(
  (ref) => const OrganizadorDisco(),
);

final organizacaoProvider = Provider<Organizacao>(Organizacao.new);

/// Renomeia e move sem desencontrar o disco, o player, a fila e a árvore.
class Organizacao {
  Organizacao(this._ref);

  final Ref _ref;

  /// Muda [de] para [para], que é o caminho completo novo.
  Future<ResultadoMudanca> mudar(String de, String para) async {
    final resultado = await _mudarNoDisco(de, para);
    if (resultado is Mudou) {
      await _ref.read(arvoreProvider.notifier).mudouDeLugar(de, resultado.para);
    }
    return resultado;
  }

  /// Primeiro tenta sem parar a música. Só se o sistema bloquear é que solta o
  /// arquivo, muda e continua do mesmo ponto.
  Future<ResultadoMudanca> _mudarNoDisco(String de, String para) async {
    final organizador = _ref.read(organizadorProvider);
    final player = _ref.read(playerProvider.notifier);
    VoidCallback? retomar;
    try {
      var resultado = await organizador.mudar(de, para);
      if (_bloqueado(resultado) && player.usa(de)) {
        retomar = await player.soltar();
        // O sistema pode demorar um instante para liberar o arquivo.
        for (var vez = 0; vez < 10 && _bloqueado(resultado); vez++) {
          if (vez > 0) {
            await Future<void>.delayed(const Duration(milliseconds: 100));
          }
          resultado = await organizador.mudar(de, para);
        }
      }
      if (resultado is Mudou) player.trocarCaminho(de, resultado.para);
      return resultado;
    } finally {
      retomar?.call();
    }
  }
}

bool _bloqueado(ResultadoMudanca resultado) =>
    resultado is NaoMudou &&
    (resultado.motivo == MotivoMudanca.emUso ||
        resultado.motivo == MotivoMudanca.semPermissao);
