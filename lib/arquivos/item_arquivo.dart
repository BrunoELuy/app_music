import 'package:path/path.dart' as p;

enum TipoItem { pasta, musica, video }

/// Null se o aplicativo não toca esse tipo de arquivo.
TipoItem? tipoDoArquivo(String nome) =>
    switch (p.extension(nome).toLowerCase()) {
      '.mp3' => TipoItem.musica,
      '.mp4' => TipoItem.video,
      _ => null,
    };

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
