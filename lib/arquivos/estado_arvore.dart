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

/// Uma pasta de onde a árvore começa. No computador é uma só; no celular, também
/// pode haver a do cartão.
class PastaPrincipal {
  const PastaPrincipal(this.caminho, {required this.nome});
  final String caminho;
  final String nome;

  @override
  bool operator ==(Object other) =>
      other is PastaPrincipal && other.caminho == caminho && other.nome == nome;

  @override
  int get hashCode => Object.hash(caminho, nome);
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
    this.principal = false,
  });

  final ItemArquivo item;
  final bool aberta;
  final bool lendo;

  /// É uma das pastas principais, que não muda de nome nem de lugar.
  final bool principal;
}

class LinhaPastaVazia extends LinhaArvore {
  const LinhaPastaVazia(super.profundidade);
}

class LinhaFalha extends LinhaArvore {
  const LinhaFalha(this.motivo, super.profundidade);
  final MotivoFalha motivo;
}

/// Pedido para mostrar um item na tela, rolando a árvore até ele.
class Destaque {
  const Destaque(this.caminho);
  final String caminho;
}

class EstadoArvore {
  const EstadoArvore({
    this.situacao = SituacaoRaiz.nenhuma,
    this.raizes = const [],
    this.falha,
    this.linhas = const [],
    this.selecionado,
    this.atualizando = false,
    this.destaque,
    this.conferida = 0,
  });

  final SituacaoRaiz situacao;
  final List<PastaPrincipal> raizes;

  /// A pasta principal, se for uma só.
  String? get raiz => raizes.length == 1 ? raizes.single.caminho : null;
  final MotivoFalha? falha;
  final List<LinhaArvore> linhas;

  /// Caminho do item selecionado.
  final String? selecionado;
  final bool atualizando;

  /// O último pedido de "Ir para o local". Um pedido novo é sempre outro
  /// objeto, mesmo que seja para o mesmo item.
  final Destaque? destaque;

  /// Muda toda vez que o disco foi conferido ou que algo nele mudou de lugar,
  /// para quem guarda uma lista das músicas saber que precisa ler de novo.
  final int conferida;
}
