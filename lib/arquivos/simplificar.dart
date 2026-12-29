const _semAcento = {
  'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', 'å': 'a', //
  'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
  'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i',
  'ó': 'o', 'ò': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o',
  'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u',
  'ç': 'c', 'ñ': 'n',
};

/// Sem maiúsculas nem acentos, para comparar nomes: "Água" vira "agua".
String simplificar(String nome) {
  final saida = StringBuffer();
  for (final codigo in nome.toLowerCase().runes) {
    // Acentos separados da letra, comuns em arquivos vindos de um Mac.
    if (codigo >= 0x300 && codigo <= 0x36f) continue;
    final letra = String.fromCharCode(codigo);
    saida.write(_semAcento[letra] ?? letra);
  }
  return saida.toString();
}
