import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import 'caminhos.dart';
import 'nomes.dart';
import 'renomear_windows.dart';

enum MotivoMudanca {
  naoExiste,
  destinoSumiu,
  semPermissao,

  /// Outro programa (ou o nosso player) está com o arquivo aberto.
  emUso,
  semEspaco,

  /// Mover uma pasta para dentro dela mesma.
  dentroDeSi,

  /// Outra mudança ainda não terminou.
  ocupado,
  outro,
}

sealed class ResultadoMudanca {
  const ResultadoMudanca();
}

class Mudou extends ResultadoMudanca {
  const Mudou(this.para, {this.sobrouOriginal = false});
  final String para;

  /// Tudo chegou ao destino, mas parte dos originais não pôde ser apagada.
  final bool sobrouOriginal;
}

/// Já existe um item com esse nome no destino. Nada mudou.
class Conflito extends ResultadoMudanca {
  const Conflito(this.livre);

  /// Caminho parecido que está livre, para manter os dois.
  final String livre;
}

/// Nada mudou.
class NaoMudou extends ResultadoMudanca {
  const NaoMudou(this.motivo);
  final MotivoMudanca motivo;
}

abstract interface class Organizador {
  /// Renomeia ou move [de] para [para], que é o caminho completo novo. Nunca
  /// substitui o que já existe e nunca lança.
  Future<ResultadoMudanca> mudar(String de, String para);
}

class OrganizadorDisco implements Organizador {
  const OrganizadorDisco({@visibleForTesting this.fingirOutroDisco = false});

  /// Faz toda mudança seguir o caminho de copiar, conferir e apagar.
  final bool fingirOutroDisco;

  @override
  Future<ResultadoMudanca> mudar(String de, String para) {
    final outroDisco = fingirOutroDisco;
    return Isolate.run(() => _mudar(de, para, outroDisco: outroDisco));
  }
}

ResultadoMudanca _mudar(String de, String para, {required bool outroDisco}) {
  try {
    final tipo = _tipo(de);
    if (tipo == FileSystemEntityType.notFound) {
      return const NaoMudou(MotivoMudanca.naoExiste);
    }
    if (de == para) return Mudou(para);
    final pastaDestino = p.dirname(para);
    if (_tipo(pastaDestino) != FileSystemEntityType.directory) {
      return const NaoMudou(MotivoMudanca.destinoSumiu);
    }
    final ehPasta = tipo == FileSystemEntityType.directory;
    if (ehPasta && _ficariaDentroDeSi(de, para)) {
      return const NaoMudou(MotivoMudanca.dentroDeSi);
    }

    final resposta = outroDisco ? _Resposta.outroDisco : _renomear(de, para);
    return switch (resposta) {
      _Resposta.ok => Mudou(para),
      _Resposta.jaExiste =>
        _ehOMesmoItem(de, para)
            ? _mudarMaiusculas(de, para)
            : Conflito(_caminhoLivre(para, ehPasta: ehPasta)),
      _Resposta.outroDisco => _levarParaOutroDisco(de, para, ehPasta: ehPasta),
      _ => NaoMudou(_motivo(resposta)),
    };
  } on FileSystemException catch (erro) {
    return NaoMudou(_motivo(_respostaDoErro(erro.osError?.errorCode)));
  }
}

FileSystemEntityType _tipo(String caminho) =>
    FileSystemEntity.typeSync(caminhoDoSistema(caminho));

bool _existe(String caminho) =>
    FileSystemEntity.typeSync(caminhoDoSistema(caminho), followLinks: false) !=
    FileSystemEntityType.notFound;

/// Compara também os endereços reais, porque um atalho pode levar de volta para
/// dentro da pasta.
bool _ficariaDentroDeSi(String de, String para) {
  if (p.isWithin(de, para)) return true;
  return estaEm(enderecoReal(de), enderecoReal(p.dirname(para)));
}

String _caminhoLivre(String para, {required bool ehPasta}) {
  final pasta = p.dirname(para);
  return nomesParecidos(p.basename(para), ehPasta: ehPasta)
      .map((nome) => p.join(pasta, nome))
      .firstWhere((caminho) => !_existe(caminho));
}

// Só maiúsculas e minúsculas

/// Em sistemas que não diferenciam maiúsculas, "a.mp3" e "A.mp3" são o mesmo
/// arquivo, e o destino parece já existir.
bool _ehOMesmoItem(String de, String para) =>
    de.toLowerCase() == para.toLowerCase() &&
    FileSystemEntity.identicalSync(
      caminhoDoSistema(de),
      caminhoDoSistema(para),
    );

/// Passa por um nome provisório, já que ir direto é recusado ou ignorado.
ResultadoMudanca _mudarMaiusculas(String de, String para) {
  final provisorio = _nomeProvisorio(p.dirname(para));
  final ida = _renomear(de, provisorio);
  if (ida != _Resposta.ok) return NaoMudou(_motivo(ida));
  final volta = _renomear(provisorio, para);
  if (volta == _Resposta.ok) return Mudou(para);
  _renomear(provisorio, de);
  return NaoMudou(_motivo(volta));
}

String _nomeProvisorio(String pasta) {
  final acaso = Random.secure();
  final partes = [
    for (var i = 0; i < 4; i++)
      acaso.nextInt(1 << 32).toRadixString(16).padLeft(8, '0'),
  ];
  return p.join(pasta, '.app_music_${partes.join()}');
}

// Entre discos diferentes

/// Copia, confere e só então apaga o original. Até tudo estar conferido, a
/// cópia fica com um nome provisório e o original não é tocado.
ResultadoMudanca _levarParaOutroDisco(
  String de,
  String para, {
  required bool ehPasta,
}) {
  if (_existe(para)) return Conflito(_caminhoLivre(para, ehPasta: ehPasta));
  final conteudo = _conteudo(de, ehPasta: ehPasta);
  if (conteudo == null) return const NaoMudou(MotivoMudanca.outro);

  final copia = _nomeProvisorio(p.dirname(para));
  try {
    if (ehPasta) Directory(caminhoDoSistema(copia)).createSync();
    for (final pasta in conteudo.pastas) {
      Directory(caminhoDoSistema(p.join(copia, pasta))).createSync();
    }
    for (final arquivo in conteudo.arquivos.keys) {
      _copiar(_junto(de, arquivo), _junto(copia, arquivo));
    }
    // Lê os dois lados de novo: o original pode ter mudado durante a cópia.
    if (_conteudo(de, ehPasta: ehPasta) != conteudo ||
        _conteudo(copia, ehPasta: ehPasta) != conteudo) {
      _apagarCopia(copia, ehPasta: ehPasta);
      return const NaoMudou(MotivoMudanca.outro);
    }
    final resposta = _renomear(copia, para);
    if (resposta != _Resposta.ok) {
      _apagarCopia(copia, ehPasta: ehPasta);
      return resposta == _Resposta.jaExiste
          ? Conflito(_caminhoLivre(para, ehPasta: ehPasta))
          : NaoMudou(_motivo(resposta));
    }
  } on FileSystemException catch (erro) {
    _apagarCopia(copia, ehPasta: ehPasta);
    return NaoMudou(_motivo(_respostaDoErro(erro.osError?.errorCode)));
  }
  final apagou = _apagarConferido(de, conteudo, ehPasta: ehPasta);
  if (!apagou && !ehPasta && _existe(de)) {
    // Um arquivo só: melhor desfazer do que deixar a música repetida.
    _apagarCopia(para, ehPasta: false);
    return const NaoMudou(MotivoMudanca.emUso);
  }
  return Mudou(para, sobrouOriginal: !apagou && _existe(de));
}

/// O que há dentro de um item, em caminhos relativos a ele. Para um arquivo, é
/// ele mesmo, com o caminho vazio.
class _Conteudo {
  _Conteudo(this.pastas, this.arquivos);

  /// Cada pasta vem depois da que a contém.
  final List<String> pastas;

  /// Tamanho de cada arquivo.
  final Map<String, int> arquivos;

  @override
  bool operator ==(Object other) =>
      other is _Conteudo &&
      setEquals(other.pastas.toSet(), pastas.toSet()) &&
      mapEquals(other.arquivos, arquivos);

  @override
  int get hashCode => Object.hash(pastas.length, arquivos.length);
}

/// Null se houver um atalho no meio: copiar o que ele aponta seria outra coisa.
_Conteudo? _conteudo(String raiz, {required bool ehPasta}) {
  final base = caminhoDoSistema(raiz);
  if (FileSystemEntity.isLinkSync(base)) return null;
  if (!ehPasta) return _Conteudo([], {'': File(base).lengthSync()});
  final pastas = <String>[];
  final arquivos = <String, int>{};
  for (final item in Directory(
    base,
  ).listSync(recursive: true, followLinks: false)) {
    final relativo = p.relative(item.path, from: base);
    switch (item) {
      case Directory():
        pastas.add(relativo);
      case File():
        arquivos[relativo] = item.lengthSync();
      default:
        return null;
    }
  }
  pastas.sort((a, b) => p.split(a).length.compareTo(p.split(b).length));
  return _Conteudo(pastas, arquivos);
}

String _junto(String raiz, String relativo) =>
    caminhoDoSistema(relativo.isEmpty ? raiz : p.join(raiz, relativo));

void _copiar(String de, String para) {
  final original = File(de);
  final copia = original.copySync(para);
  try {
    // Garante que a cópia chegou ao pendrive antes de o original ser apagado.
    copia.openSync(mode: FileMode.append)
      ..flushSync()
      ..closeSync();
    copia.setLastModifiedSync(original.lastModifiedSync());
  } on FileSystemException {
    // Arquivo somente leitura: a cópia já traz a data e o tamanho é conferido.
  }
}

/// Apaga só o que foi conferido. O que tiver aparecido depois fica onde está.
bool _apagarConferido(
  String raiz,
  _Conteudo conteudo, {
  required bool ehPasta,
}) {
  var apagouTudo = true;
  void apagar(FileSystemEntity item) {
    try {
      if (Platform.isWindows) liberarParaApagar(item.path);
      item.deleteSync();
    } on FileSystemException {
      apagouTudo = false;
    }
  }

  for (final arquivo in conteudo.arquivos.keys) {
    apagar(File(_junto(raiz, arquivo)));
  }
  for (final pasta in conteudo.pastas.reversed) {
    apagar(Directory(_junto(raiz, pasta)));
  }
  if (ehPasta) apagar(Directory(caminhoDoSistema(raiz)));
  return apagouTudo;
}

/// Desfaz uma cópia feita por nós. O original continua no lugar dele.
void _apagarCopia(String copia, {required bool ehPasta}) {
  if (!_existe(copia)) return;
  try {
    final conteudo = _conteudo(copia, ehPasta: ehPasta);
    if (conteudo != null) _apagarConferido(copia, conteudo, ehPasta: ehPasta);
  } on FileSystemException {
    // Sobra só um arquivo provisório, que a árvore não mostra.
  }
}

// Sistema

enum _Resposta {
  ok,
  jaExiste,
  outroDisco,
  naoExiste,
  semPermissao,
  emUso,
  semEspaco,
  outro,
}

MotivoMudanca _motivo(_Resposta resposta) => switch (resposta) {
  _Resposta.naoExiste => MotivoMudanca.naoExiste,
  _Resposta.semPermissao => MotivoMudanca.semPermissao,
  _Resposta.emUso => MotivoMudanca.emUso,
  _Resposta.semEspaco => MotivoMudanca.semEspaco,
  _ => MotivoMudanca.outro,
};

/// Só renomeia; quem chama decide o que fazer com cada resposta.
_Resposta _renomear(String de, String para) {
  if (Platform.isWindows) {
    final codigo = renomearNoWindows(de, para);
    if (codigo == null) return _Resposta.ok;
    // O código nem sempre chega (vem 0), então o que dá para conferir é
    // conferido, e o que sobra é bloqueio.
    if (_existe(para)) return _Resposta.jaExiste;
    if (!_existe(de)) return _Resposta.naoExiste;
    // Para pastas em discos diferentes, o Windows diz só "acesso negado".
    if (p.rootPrefix(p.absolute(de)).toLowerCase() !=
        p.rootPrefix(p.absolute(para)).toLowerCase()) {
      return _Resposta.outroDisco;
    }
    return codigo == 0 ? _Resposta.semPermissao : _respostaDoErro(codigo);
  }
  // Nos outros sistemas não há como pedir "só se não existir" ao Dart; confere
  // logo antes.
  if (_existe(para)) return _Resposta.jaExiste;
  try {
    switch (FileSystemEntity.typeSync(de, followLinks: false)) {
      case FileSystemEntityType.directory:
        Directory(de).renameSync(para);
      case FileSystemEntityType.link:
        Link(de).renameSync(para);
      default:
        File(de).renameSync(para);
    }
    return _Resposta.ok;
  } on FileSystemException catch (erro) {
    return _respostaDoErro(erro.osError?.errorCode);
  }
}

_Resposta _respostaDoErro(int? codigo) => Platform.isWindows
    ? switch (codigo) {
        2 || 3 => _Resposta.naoExiste,
        5 => _Resposta.semPermissao,
        17 => _Resposta.outroDisco,
        32 || 33 => _Resposta.emUso,
        39 || 112 => _Resposta.semEspaco,
        80 || 183 => _Resposta.jaExiste,
        _ => _Resposta.outro,
      }
    : switch (codigo) {
        2 => _Resposta.naoExiste,
        1 || 13 || 30 => _Resposta.semPermissao,
        18 => _Resposta.outroDisco,
        16 || 26 => _Resposta.emUso,
        28 => _Resposta.semEspaco,
        17 || 39 => _Resposta.jaExiste,
        _ => _Resposta.outro,
      };
