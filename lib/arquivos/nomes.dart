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

final _numerado = RegExp(r'^(.+) \((\d{1,6})\)$');

/// "Faixa.mp3", "Faixa (2).mp3", "Faixa (3).mp3"... Se o nome já é numerado,
/// continua a contagem.
Iterable<String> nomesParecidos(String nome, {required bool ehPasta}) sync* {
  final (base, extensao) = separarExtensao(nome, ehPasta: ehPasta);
  final partes = _numerado.firstMatch(base);
  final raiz = partes?.group(1) ?? base;
  var numero = int.parse(partes?.group(2) ?? '1');
  while (true) {
    final sufixo = ' (${++numero})$extensao';
    final sobra = 255 - sufixo.length;
    final cortada = raiz.length > sobra
        ? raiz.substring(0, sobra).trimRight()
        : raiz;
    yield '$cortada$sufixo';
  }
}
