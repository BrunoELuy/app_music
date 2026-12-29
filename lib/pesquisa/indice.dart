import '../arquivos/item_arquivo.dart';
import '../arquivos/nomes.dart';
import '../arquivos/simplificar.dart';

/// As músicas em que a pesquisa procura, com os nomes já prontos para comparar:
/// a cada letra digitada, só resta procurar.
class Indice {
  Indice(this._musicas)
    : _nomes = [
        for (final musica in _musicas)
          // Com a extensão, "mp" acharia todas.
          simplificar(separarExtensao(musica.nome, ehPasta: false).$1),
      ];

  final List<ItemArquivo> _musicas;
  final List<String> _nomes;

  static final _espacos = RegExp(r'\s+');

  /// As músicas cujo nome tem todas as palavras de [termo], em qualquer ordem e
  /// mesmo que incompletas. Vêm na ordem da árvore.
  List<ItemArquivo> procurar(String termo) {
    final palavras = simplificar(termo.trim()).split(_espacos);
    return [
      for (final (i, nome) in _nomes.indexed)
        if (palavras.every(nome.contains)) _musicas[i],
    ];
  }
}
