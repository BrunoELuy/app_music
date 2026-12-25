import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../arquivos/aparelho.dart';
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
  bool _ocupado = false;

  /// Muda [de] para [para], que é o caminho completo novo. Uma mudança por vez.
  Future<ResultadoMudanca> mudar(String de, String para) async {
    if (_ocupado) return const NaoMudou(MotivoMudanca.ocupado);
    _ocupado = true;
    try {
      final resultado = await _mudarNoDisco(de, para);
      if (resultado is Mudou) {
        _avisarAparelho([de, resultado.para]);
        await _ref
            .read(arvoreProvider.notifier)
            .mudouDeLugar(de, resultado.para);
      }
      return resultado;
    } finally {
      _ocupado = false;
    }
  }

  /// Sem esperar: a mudança já está feita, e o aviso só serve aos outros
  /// aplicativos.
  void _avisarAparelho(List<String> caminhos) => _ref
      .read(aparelhoProvider)
      ?.avisarMudanca(caminhos)
      .catchError((Object erro) => debugPrint('Falha ao avisar: $erro'));

  /// Primeiro tenta sem parar a música. Só se o sistema bloquear é que solta o
  /// arquivo, muda e continua do mesmo ponto.
  Future<ResultadoMudanca> _mudarNoDisco(String de, String para) async {
    final organizador = _ref.read(organizadorProvider);
    final player = _ref.read(playerProvider.notifier);
    VoidCallback? retomar;
    try {
      // Entre discos, o original é apagado no final e já precisa estar solto.
      if (_discosDiferentes(de, para) && player.usa(de)) {
        retomar = await player.soltar();
      }
      var resultado = await organizador.mudar(de, para);
      if (_bloqueado(resultado) && player.usa(de)) {
        retomar ??= await player.soltar();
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

bool _discosDiferentes(String a, String b) =>
    p.rootPrefix(a).toLowerCase() != p.rootPrefix(b).toLowerCase();
