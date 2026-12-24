import 'item_arquivo.dart';
import 'leitor_pastas.dart';

enum SituacaoRaiz {
  /// Nenhuma pasta foi escolhida ainda.
  nenhuma,
  carregando,
  pronta,

  /// A pasta escolhida não pôde ser aberta (pendrive removido, por exemplo).
  indisponivel,
}

/// Uma linha visível da árvore. A árvore é entregue já achatada, para a lista
/// montar na tela só as linhas que aparecem.
sealed class LinhaArvore {
  const LinhaArvore(this.profundidade);
  final int profundidade;
}

class LinhaItem extends LinhaArvore {
  const LinhaItem(
    this.item,
    super.profundidade, {
    this.aberta = false,
    this.lendo = false,
  });

  final ItemArquivo item;
  final bool aberta;
  final bool lendo;
}

class LinhaPastaVazia extends LinhaArvore {
  const LinhaPastaVazia(super.profundidade);
}

class LinhaFalha extends LinhaArvore {
  const LinhaFalha(this.motivo, super.profundidade);
  final MotivoFalha motivo;
}

class EstadoArvore {
  const EstadoArvore({
    this.situacao = SituacaoRaiz.nenhuma,
    this.raiz,
    this.falha,
    this.linhas = const [],
    this.selecionado,
    this.atualizando = false,
  });

  final SituacaoRaiz situacao;
  final String? raiz;
  final MotivoFalha? falha;
  final List<LinhaArvore> linhas;

  /// Caminho do item selecionado.
  final String? selecionado;
  final bool atualizando;
}
