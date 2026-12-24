import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../arquivos/item_arquivo.dart';
import '../arquivos/organizador.dart';
import '../organizacao/organizacao.dart';
import 'avisos.dart';
import 'seletor_pasta.dart';
import 'textos.dart';

/// Troca o nome de [item] por [nome], que já vem com a extensão.
Future<void> renomearItem(
  BuildContext context,
  WidgetRef ref,
  ItemArquivo item,
  String nome,
) => _mudar(context, ref, item, p.join(p.dirname(item.caminho), nome));

Future<void> moverItem(
  BuildContext context,
  WidgetRef ref,
  ItemArquivo item,
  String pasta,
) async {
  if (p.equals(p.dirname(item.caminho), pasta)) {
    mostrarAviso(
      ScaffoldMessenger.of(context),
      '"${item.nome}" já está nessa pasta.',
    );
    return;
  }
  await _mudar(context, ref, item, p.join(pasta, item.nome));
}

/// Pergunta para onde e move.
Future<void> escolherOndeMover(
  BuildContext context,
  WidgetRef ref,
  ItemArquivo item,
) async {
  final pasta = await escolherPasta(
    ScaffoldMessenger.of(context),
    ref.read(seletorPastaProvider),
    pastaInicial: p.dirname(item.caminho),
    botao: 'Mover para cá',
  );
  if (pasta == null || !context.mounted) return;
  await moverItem(context, ref, item, pasta);
}

Future<void> _mudar(
  BuildContext context,
  WidgetRef ref,
  ItemArquivo item,
  String para,
) async {
  final mensagens = ScaffoldMessenger.of(context);
  final resultado = await ref
      .read(organizacaoProvider)
      .mudar(item.caminho, para);
  switch (resultado) {
    case Mudou():
      _avisarMudanca(mensagens, item, resultado);
    case NaoMudou(:final motivo):
      mostrarAviso(mensagens, textoNaoMudou(item.nome, motivo));
    case Conflito():
      mostrarAviso(
        mensagens,
        'Já existe "${p.basename(para)}" nesta pasta. Nada mudou.',
      );
  }
}

void _avisarMudanca(
  ScaffoldMessengerState mensagens,
  ItemArquivo item,
  Mudou mudanca,
) {
  mostrarAviso(
    mensagens,
    textoMudou(item.caminho, mudanca.para, sobrou: mudanca.sobrouOriginal),
  );
}
