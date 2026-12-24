import 'dart:io';

import 'package:path/path.dart' as p;

import 'item_arquivo.dart';

sealed class ResultadoLeitura {
  const ResultadoLeitura();
}

class PastaLida extends ResultadoLeitura {
  const PastaLida(this.itens);
  final List<ItemArquivo> itens;
}

abstract interface class LeitorPastas {
  /// Lê só o primeiro nível de cada pasta.
  Future<Map<String, ResultadoLeitura>> ler(List<String> caminhos);
}

class LeitorPastasDisco implements LeitorPastas {
  const LeitorPastasDisco();

  @override
  Future<Map<String, ResultadoLeitura>> ler(List<String> caminhos) async => {
    for (final c in caminhos) c: _lerPasta(c),
  };
}

ResultadoLeitura _lerPasta(String caminho) {
  final itens = [
    for (final entidade in Directory(caminho).listSync())
      ?_paraItem(caminho, entidade),
  ];
  return PastaLida(itens);
}

ItemArquivo? _paraItem(String pasta, FileSystemEntity entidade) {
  final nome = p.basename(entidade.path);

  final TipoItem tipo;
  if (entidade is Directory) {
    tipo = TipoItem.pasta;
  } else if (entidade is File) {
    switch (p.extension(nome).toLowerCase()) {
      case '.mp3':
        tipo = TipoItem.musica;
      case '.mp4':
        tipo = TipoItem.video;
      default:
        return null;
    }
  } else {
    return null;
  }
  return ItemArquivo(caminho: p.join(pasta, nome), nome: nome, tipo: tipo);
}
