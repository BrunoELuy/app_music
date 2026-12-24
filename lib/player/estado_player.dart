import 'package:path/path.dart' as p;

import '../arquivos/item_arquivo.dart';

/// Uma entrada da fila. O mesmo arquivo pode estar na fila mais de uma vez,
/// por isso cada entrada tem o seu [id].
class FaixaFila {
  const FaixaFila(this.id, this.item, {this.falhou = false});

  final int id;
  final ItemArquivo item;

  /// Não foi possível tocar na última tentativa.
  final bool falhou;

  String get nome => p.basenameWithoutExtension(item.nome);
}

class EstadoPlayer {
  const EstadoPlayer({
    this.fila = const [],
    this.idAtual,
    this.tocando = false,
    this.terminou = false,
    this.volume = 100,
    this.mudo = false,
  });

  final List<FaixaFila> fila;
  final int? idAtual;
  final bool tocando;

  /// A faixa atual tocou até o fim e não havia outra depois dela.
  final bool terminou;

  /// De 0 a 100. Continua guardado enquanto está no mudo.
  final double volume;
  final bool mudo;

  /// -1 se não houver faixa atual.
  int get indiceAtual => fila.indexWhere((f) => f.id == idAtual);

  FaixaFila? get atual {
    final i = indiceAtual;
    return i < 0 ? null : fila[i];
  }

  FaixaFila? get proxima {
    final i = indiceAtual;
    return i < 0 || i + 1 >= fila.length ? null : fila[i + 1];
  }

  /// Pula as que falharam: voltar para uma delas traria a pessoa direto de
  /// volta para a faixa atual.
  FaixaFila? get anterior {
    for (var i = indiceAtual - 1; i >= 0; i--) {
      if (!fila[i].falhou) return fila[i];
    }
    return null;
  }

  EstadoPlayer copyWith({
    List<FaixaFila>? fila,
    int? Function()? idAtual,
    bool? tocando,
    bool? terminou,
    double? volume,
    bool? mudo,
  }) => EstadoPlayer(
    fila: fila ?? this.fila,
    idAtual: idAtual == null ? this.idAtual : idAtual(),
    tocando: tocando ?? this.tocando,
    terminou: terminou ?? this.terminou,
    volume: volume ?? this.volume,
    mudo: mudo ?? this.mudo,
  );
}
