import 'dart:io';

import 'package:path/path.dart' as p;

/// O caminho como o Windows precisa receber para aceitar mais de uns 250
/// caracteres. Nos outros sistemas, o próprio caminho.
String caminhoDoSistema(String caminho) {
  if (!Platform.isWindows || caminho.startsWith(r'\\?\')) return caminho;
  final completo = p.normalize(p.absolute(caminho));
  return completo.startsWith(r'\\')
      ? r'\\?\UNC\' + completo.substring(2)
      : r'\\?\' + completo;
}

/// Endereço sem atalhos. Alguns discos virtuais não sabem responder; aí vale o
/// caminho como veio.
String enderecoReal(String pasta) {
  try {
    return Directory(pasta).resolveSymbolicLinksSync();
  } on FileSystemException {
    return pasta;
  }
}

/// [caminho] é o próprio [lugar] ou está dentro dele.
bool estaEm(String lugar, String caminho) =>
    p.equals(lugar, caminho) || p.isWithin(lugar, caminho);

/// Onde [caminho] foi parar depois que [de] passou a ser [para].
String depoisDaMudanca(String caminho, String de, String para) {
  if (p.equals(caminho, de)) return para;
  if (!p.isWithin(de, caminho)) return caminho;
  return p.join(para, p.relative(caminho, from: de));
}
