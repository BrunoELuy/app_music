import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../arquivos/item_arquivo.dart';
import '../arquivos/organizador.dart';
import '../organizacao/organizacao.dart';
import 'avisos.dart';
import 'textos.dart';

/// Troca o nome de [item] por [nome], que já vem com a extensão.
Future<void> renomearItem(
  BuildContext context,
  WidgetRef ref,
  ItemArquivo item,
  String nome,
) => _mudar(context, ref, item, p.join(p.dirname(item.caminho), nome));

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
