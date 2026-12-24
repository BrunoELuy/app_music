import 'dart:io';
import 'dart:isolate';
import 'dart:math';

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

  outro,
}

sealed class ResultadoMudanca {
  const ResultadoMudanca();
}

class Mudou extends ResultadoMudanca {
  const Mudou(this.para);
  final String para;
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
  const OrganizadorDisco();

  @override
  Future<ResultadoMudanca> mudar(String de, String para) =>
      Isolate.run(() => _mudar(de, para));
}

ResultadoMudanca _mudar(String de, String para) {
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

    final resposta = _renomear(de, para);
    return switch (resposta) {
      _Resposta.ok => Mudou(para),
      _Resposta.jaExiste =>
        _ehOMesmoItem(de, para)
            ? _mudarMaiusculas(de, para)
            : Conflito(_caminhoLivre(para, ehPasta: ehPasta)),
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
