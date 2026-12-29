import 'package:flutter/material.dart';

import 'dica.dart';

class OpcaoMenu {
  const OpcaoMenu(this.icone, this.texto, this.aoEscolher);

  final IconData icone;
  final String texto;

  /// Null deixa a opção apagada.
  final VoidCallback? aoEscolher;
}

/// Abre o menu no ponto [posicao] da tela.
Future<void> abrirMenu(
  BuildContext context,
  Offset posicao,
  List<OpcaoMenu> opcoes,
) async {
  final tela = Overlay.of(context).context.findRenderObject()! as RenderBox;
  final escolhida = await showMenu<OpcaoMenu>(
    context: context,
    position: RelativeRect.fromRect(
      tela.globalToLocal(posicao) & Size.zero,
      Offset.zero & tela.size,
    ),
    items: [
      for (final opcao in opcoes)
        PopupMenuItem(
          value: opcao,
          enabled: opcao.aoEscolher != null,
          child: Row(
            children: [
              Icon(opcao.icone, size: 22),
              const SizedBox(width: 12),
              Flexible(
                child: Text(opcao.texto, style: const TextStyle(fontSize: 16)),
              ),
            ],
          ),
        ),
    ],
  );
  escolhida?.aoEscolher?.call();
}

/// Os três pontinhos de uma linha.
class BotaoMenu extends StatelessWidget {
  const BotaoMenu({super.key, required this.opcoes, this.tamanho = 36});

  /// Montadas só quando o menu abre.
  final List<OpcaoMenu> Function() opcoes;
  final double tamanho;

  @override
  Widget build(BuildContext context) {
    return Dica(
      texto: 'Mais opções',
      child: IconButton(
        iconSize: 22,
        padding: EdgeInsets.zero,
        constraints: BoxConstraints.tightFor(width: tamanho, height: tamanho),
        icon: const Icon(Icons.more_vert),
        onPressed: () {
          final botao = context.findRenderObject()! as RenderBox;
          abrirMenu(
            context,
            botao.localToGlobal(botao.size.bottomLeft(Offset.zero)),
            opcoes(),
          );
        },
      ),
    );
  }
}
