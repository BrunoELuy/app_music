import 'package:flutter/material.dart';

import '../arquivos/estado_arvore.dart';
import '../arquivos/item_arquivo.dart';
import 'aparecer_depois.dart';
import 'dica.dart';
import 'menu.dart';

class LinhaDeItem extends StatelessWidget {
  const LinhaDeItem({
    super.key,
    required this.linha,
    required this.recuo,
    required this.selecionada,
    required this.aoClicar,
    required this.opcoes,
  });

  final LinhaItem linha;
  final double recuo;
  final bool selecionada;
  final VoidCallback aoClicar;
  final List<OpcaoMenu> Function() opcoes;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final item = linha.item;
    final (icone, corIcone) = switch (item.tipo) {
      TipoItem.pasta => (
        linha.aberta ? Icons.folder_open : Icons.folder,
        const Color(0xFFE0A030),
      ),
      TipoItem.musica => (Icons.play_circle_outline, cores.primary),
      TipoItem.video => (Icons.movie_outlined, cores.tertiary),
    };
    return Semantics(
      expanded: item.ehPasta ? linha.aberta : null,
      selected: selecionada,
      child: Ink(
        color: selecionada ? cores.secondaryContainer : null,
        child: InkWell(
          onTap: aoClicar,
          onSecondaryTapUp: (toque) =>
              abrirMenu(context, toque.globalPosition, opcoes()),
          child: Padding(
            padding: EdgeInsets.only(left: recuo + 4, right: 4),
            child: Row(
              children: [
                SizedBox(
                  width: 28,
                  child: item.ehPasta
                      ? Icon(linha.aberta ? Icons.remove : Icons.add, size: 20)
                      : null,
                ),
                Icon(icone, size: 24, color: corIcone),
                const SizedBox(width: 8),
                Expanded(
                  child: Dica(
                    texto: item.nome,
                    soSeCortado: true,
                    child: Text(
                      item.nome,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ),
                if (linha.lendo)
                  const AparecerDepois(
                    child: SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                BotaoMenu(opcoes: opcoes),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class LinhaDeAviso extends StatelessWidget {
  const LinhaDeAviso({
    super.key,
    required this.texto,
    required this.recuo,
    this.falha = false,
  });

  final String texto;
  final double recuo;
  final bool falha;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(left: recuo + 32, right: 12),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Dica(
          texto: texto,
          soSeCortado: true,
          child: Text(
            texto,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15,
              fontStyle: FontStyle.italic,
              color: falha ? cores.error : cores.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class LinhasGuia extends CustomPainter {
  const LinhasGuia({
    required this.niveis,
    required this.recuo,
    required this.cor,
  });

  final int niveis;
  final double recuo;
  final Color cor;

  @override
  void paint(Canvas canvas, Size size) {
    final tinta = Paint()..color = cor;
    for (var nivel = 0; nivel < niveis; nivel++) {
      // Alinhada ao centro do + da pasta daquele nível.
      final x = nivel * recuo + 18;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), tinta);
    }
  }

  @override
  bool shouldRepaint(LinhasGuia antiga) =>
      niveis != antiga.niveis || recuo != antiga.recuo || cor != antiga.cor;
}
