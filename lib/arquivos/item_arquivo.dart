enum TipoItem { pasta, musica, video }

/// Uma pasta ou um arquivo que aparece na árvore.
class ItemArquivo {
  const ItemArquivo({
    required this.caminho,
    required this.nome,
    required this.tipo,
  });

  final String caminho;
  final String nome;
  final TipoItem tipo;

  bool get ehPasta => tipo == TipoItem.pasta;
}
