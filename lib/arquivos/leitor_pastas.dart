import 'dart:io';
import 'dart:isolate';

import 'package:path/path.dart' as p;

import 'item_arquivo.dart';
import 'ordem_natural.dart';

enum MotivoFalha { naoExiste, semPermissao, outro }

sealed class ResultadoLeitura {
  const ResultadoLeitura();
}

class PastaLida extends ResultadoLeitura {
  const PastaLida(this.itens);
  final List<ItemArquivo> itens;
}

class FalhaLeitura extends ResultadoLeitura {
  const FalhaLeitura(this.motivo);
  final MotivoFalha motivo;
}

class MusicasDaPasta {
  const MusicasDaPasta(this.itens, {this.houveFalha = false});
  final List<ItemArquivo> itens;

  /// Alguma das pastas não pôde ser lida; as músicas dela ficaram de fora.
  final bool houveFalha;
}

abstract interface class LeitorPastas {
  /// Lê só o primeiro nível de cada pasta. Nunca lança: a falha de uma pasta
  /// vem no resultado dela.
  Future<Map<String, ResultadoLeitura>> ler(List<String> caminhos);

  /// Todas as músicas e vídeos de [caminho] e das pastas dentro dela, na ordem
  /// em que aparecem na árvore. Também nunca lança.
  Future<MusicasDaPasta> lerMusicas(String caminho);
}

class LeitorPastasDisco implements LeitorPastas {
  const LeitorPastasDisco();

  /// Lê e ordena fora da thread da interface, para a tela não travar em pastas
  /// com milhares de arquivos.
  @override
  Future<Map<String, ResultadoLeitura>> ler(List<String> caminhos) =>
      Isolate.run(() => {for (final c in caminhos) c: _lerPasta(c)});

  @override
  Future<MusicasDaPasta> lerMusicas(String caminho) =>
      Isolate.run(() => _lerMusicas(caminho));
}

MusicasDaPasta _lerMusicas(String raiz) {
  final musicas = <ItemArquivo>[];
  var houveFalha = false;

  void percorrer(String caminho) {
    switch (_lerPasta(caminho)) {
      case FalhaLeitura():
        houveFalha = true;
      case PastaLida(:final itens):
        for (final item in itens) {
          if (item.ehPasta) {
            percorrer(item.caminho);
          } else {
            musicas.add(item);
          }
        }
    }
  }

  percorrer(raiz);
  return MusicasDaPasta(musicas, houveFalha: houveFalha);
}

const _pastasDoSistema = {r'$recycle.bin', 'system volume information'};

ResultadoLeitura _lerPasta(String caminho) {
  final pasta = Directory(caminho);
  try {
    final itens = [
      for (final entidade in Directory(_paraListar(caminho)).listSync())
        ?_paraItem(caminho, entidade),
    ];
    return PastaLida(_ordenar(itens));
  } on FileSystemException catch (erro) {
    if (erro is PathAccessException) {
      return const FalhaLeitura(MotivoFalha.semPermissao);
    }
    return FalhaLeitura(
      pasta.existsSync() ? MotivoFalha.outro : MotivoFalha.naoExiste,
    );
  }
}

/// No Windows, listar uma pasta com caminho de uns 250 caracteres ou mais só
/// funciona com o prefixo `\\?\`. As outras operações do Dart já cuidam disso.
String _paraListar(String caminho) {
  if (!Platform.isWindows ||
      caminho.length < 240 ||
      caminho.startsWith(r'\\?\')) {
    return caminho;
  }
  final completo = p.normalize(p.absolute(caminho));
  return completo.startsWith(r'\\')
      ? r'\\?\UNC\' + completo.substring(2)
      : r'\\?\' + completo;
}

ItemArquivo? _paraItem(String pasta, FileSystemEntity entidade) {
  final nome = p.basename(entidade.path);
  if (nome.startsWith('.')) return null;

  final TipoItem? tipo;
  if (entidade is Directory) {
    if (_pastasDoSistema.contains(nome.toLowerCase())) return null;
    tipo = TipoItem.pasta;
  } else {
    tipo = entidade is File ? tipoDoArquivo(nome) : null;
  }
  if (tipo == null) return null;
  return ItemArquivo(caminho: p.join(pasta, nome), nome: nome, tipo: tipo);
}

List<ItemArquivo> _ordenar(List<ItemArquivo> itens) {
  final comChave = [for (final item in itens) (ChaveNatural(item.nome), item)];
  comChave.sort((a, b) {
    if (a.$2.ehPasta != b.$2.ehPasta) return a.$2.ehPasta ? -1 : 1;
    return a.$1.compareTo(b.$1);
  });
  return [for (final (_, item) in comChave) item];
}
