import 'package:app_music/arquivos/organizador.dart';
import 'package:path/path.dart' as p;

import 'leitor_falso.dart';

/// Muda o disco de mentira do [LeitorFalso] e anota cada pedido.
class OrganizadorFalso implements Organizador {
  OrganizadorFalso(this.leitor);

  final LeitorFalso leitor;
  final pedidos = <(String, String)>[];

  /// Resposta para o próximo pedido, no lugar da mudança.
  ResultadoMudanca? resposta;

  /// Quanto cada mudança demora.
  Duration demora = Duration.zero;

  @override
  Future<ResultadoMudanca> mudar(String de, String para) async {
    // No Windows, o caminho novo chega com a barra invertida.
    de = de.replaceAll(r'\', '/');
    para = para.replaceAll(r'\', '/');
    pedidos.add((de, para));
    if (demora > Duration.zero) await Future<void>.delayed(demora);
    if (resposta case final pronta?) {
      resposta = null;
      return pronta;
    }

    final pastas = leitor.pastas;
    final origem = pastas[p.posix.dirname(de)]!;
    final destino = pastas[p.posix.dirname(para)]!;
    final antigo = p.posix.basename(de);
    final novo = p.posix.basename(para);
    if (destino.contains(novo) || destino.contains('$novo/')) {
      return Conflito(
        '${p.posix.withoutExtension(para)} (2)${p.posix.extension(para)}',
      );
    }
    final ehPasta = origem.remove('$antigo/');
    if (!ehPasta) origem.remove(antigo);
    destino.add(ehPasta ? '$novo/' : novo);
    for (final pasta in pastas.keys.toList()) {
      if (pasta == de || pasta.startsWith('$de/')) {
        pastas['$para${pasta.substring(de.length)}'] = pastas.remove(pasta)!;
      }
    }
    return Mudou(para);
  }
}
