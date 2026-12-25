import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../arquivos/aparelho.dart';
import '../arquivos/item_arquivo.dart';
import '../arquivos/organizador.dart';
import '../organizacao/organizacao.dart';
import 'avisos.dart';
import 'celular/escolher_pasta.dart';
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
  // A janela de pastas do Android não dá o caminho no disco.
  final escolha = ref.read(aparelhoProvider) != null
      ? escolherPastaNoCelular(context, item)
      : escolherPasta(
          ScaffoldMessenger.of(context),
          ref.read(seletorPastaProvider),
          pastaInicial: p.dirname(item.caminho),
          botao: 'Mover para cá',
        );
  final pasta = await escolha;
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
  final organizacao = ref.read(organizacaoProvider);
  while (true) {
    final resultado = await _comEspera(
      mensagens,
      organizacao.mudar(item.caminho, para),
    );
    switch (resultado) {
      case Mudou():
        _avisarMudanca(mensagens, organizacao, item, resultado);
        return;
      case NaoMudou(:final motivo):
        mostrarAviso(mensagens, textoNaoMudou(item.nome, motivo));
        return;
      case Conflito(:final livre):
        if (!context.mounted) return;
        final manter = await _perguntarSeMantemOsDois(context, para, livre);
        if (!manter || !context.mounted) return;
        para = livre;
    }
  }
}

/// Copiar para outro disco pode demorar; mudar no mesmo disco é na hora e não
/// precisa de aviso.
Future<ResultadoMudanca> _comEspera(
  ScaffoldMessengerState mensagens,
  Future<ResultadoMudanca> mudanca,
) async {
  final aviso = Timer(
    const Duration(milliseconds: 700),
    () => mostrarAviso(
      mensagens,
      'Movendo... Não feche o aplicativo nem tire o pendrive.',
      duracao: const Duration(days: 1),
    ),
  );
  try {
    return await mudanca;
  } finally {
    if (!aviso.isActive) mensagens.clearSnackBars();
    aviso.cancel();
  }
}

void _avisarMudanca(
  ScaffoldMessengerState mensagens,
  Organizacao organizacao,
  ItemArquivo item,
  Mudou mudanca,
) {
  mostrarAviso(
    mensagens,
    textoMudou(item.caminho, mudanca.para, sobrou: mudanca.sobrouOriginal),
    // Com sobras no lugar antigo, voltar daria sempre em conflito.
    acao: mudanca.sobrouOriginal
        ? null
        : SnackBarAction(
            label: 'Desfazer',
            onPressed: () async {
              final volta = await _comEspera(
                mensagens,
                organizacao.mudar(mudanca.para, item.caminho),
              );
              mostrarAviso(mensagens, textoDesfazer(item.nome, volta));
            },
          ),
  );
}

Future<bool> _perguntarSeMantemOsDois(
  BuildContext context,
  String para,
  String livre,
) async {
  const letra = TextStyle(fontSize: 18);
  final resposta = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Já existe "${p.basename(para)}" nesta pasta'),
      content: Text(
        'Nada foi substituído. Você pode manter os dois, e este passa a se '
        'chamar "${p.basename(livre)}".',
        style: letra,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancelar', style: letra),
        ),
        FilledButton(
          autofocus: true,
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Manter os dois', style: letra),
        ),
      ],
    ),
  );
  return resposta ?? false;
}
