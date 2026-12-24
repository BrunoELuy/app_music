import 'package:path/path.dart' as p;

enum ProblemaNome {
  vazio,
  caractere,
  pontoOuEspacoNoFim,

  /// Os sistemas escondem o que começa com ponto, e a árvore também.
  comecaComPonto,

  /// Nome que o Windows guarda para si, como CON e LPT1.
  reservado,
  longo,
}

final _proibidos = RegExp(r'[\\/:*?"<>|\x00-\x1f]');
final _reservados = RegExp(
  r'^(con|prn|aux|nul|conin\$|conout\$|(com|lpt)[0-9¹²³])$',
  caseSensitive: false,
);

/// Null se [nome] serve. As regras são as do Windows em todas as plataformas,
/// para a coleção poder ir de um aparelho para o outro. [extensao] entra só na
/// conta do tamanho e não faz parte do nome.
ProblemaNome? problemaNoNome(String nome, {String extensao = ''}) {
  if (nome.trim().isEmpty) return ProblemaNome.vazio;
  if (_proibidos.hasMatch(nome)) return ProblemaNome.caractere;
  if (nome.startsWith('.')) return ProblemaNome.comecaComPonto;
  if (nome.endsWith('.') || nome.endsWith(' ')) {
    return ProblemaNome.pontoOuEspacoNoFim;
  }
  // "CON.ao vivo.mp3" também é reservado: vale o que vem antes do ponto.
  if (_reservados.hasMatch(nome.split('.').first.trimRight())) {
    return ProblemaNome.reservado;
  }
  if (nome.length + extensao.length > 255) return ProblemaNome.longo;
  return null;
}

/// Separa "Faixa.mp3" em "Faixa" e ".mp3". Pastas não têm extensão: em
/// "AC.DC", o ponto faz parte do nome.
(String nome, String extensao) separarExtensao(
  String nome, {
  required bool ehPasta,
}) => ehPasta
    ? (nome, '')
    : (p.basenameWithoutExtension(nome), p.extension(nome));
