import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../arquivos/arvore_controller.dart';
import '../arquivos/item_arquivo.dart';
import 'indice.dart';

/// Quanto esperar depois da última letra, para não procurar a cada tecla de quem
/// digita depressa.
const esperaDaPesquisa = Duration(milliseconds: 250);

final pesquisaProvider = NotifierProvider<PesquisaController, EstadoPesquisa>(
  PesquisaController.new,
);

class EstadoPesquisa {
  const EstadoPesquisa({
    this.texto = '',
    this.termo = '',
    this.resultados,
    this.houveFalha = false,
  });

  /// O que está escrito no campo.
  final String texto;

  /// O que está sendo procurado: o texto de quando a pessoa parou de digitar.
  /// Vazio, a tela mostra a árvore.
  final String termo;

  /// Null enquanto as pastas são lidas pela primeira vez.
  final List<ItemArquivo>? resultados;

  /// Alguma pasta não pôde ser lida; as músicas dela ficaram de fora.
  final bool houveFalha;

  bool get ativa => termo.isNotEmpty;
}

/// Procura músicas pelo nome em todas as pastas, inclusive nas que a árvore
/// ainda não abriu.
class PesquisaController extends Notifier<EstadoPesquisa> {
  Indice? _indice;
  bool _houveFalha = false;
  Timer? _espera;

  /// Número da leitura mais recente, para descartar as que ficaram para trás.
  int _leitura = 0;

  @override
  EstadoPesquisa build() {
    ref.onDispose(() => _espera?.cancel());
    ref.listen(arvoreProvider.select((e) => e.raizes), (_, _) {
      _leitura++;
      _indice = null;
      limpar();
    });
    ref.listen(arvoreProvider.select((e) => e.conferida), (_, _) {
      if (state.texto.trim().isNotEmpty) _ler();
    });
    return const EstadoPesquisa();
  }

  void digitar(String texto) {
    final procurava = state.texto.trim().isNotEmpty;
    _espera?.cancel();
    if (texto.trim().isEmpty) {
      state = EstadoPesquisa(texto: texto);
      return;
    }
    state = EstadoPesquisa(
      texto: texto,
      termo: state.termo,
      resultados: state.resultados,
      houveFalha: state.houveFalha,
    );
    // A leitura das pastas aproveita a espera.
    if (!procurava) _ler();
    _espera = Timer(esperaDaPesquisa, () => _procurar(texto.trim()));
  }

  void limpar() => digitar('');

  void _procurar(String termo) => state = EstadoPesquisa(
    texto: state.texto,
    termo: termo,
    resultados: _indice?.procurar(termo),
    houveFalha: _houveFalha,
  );

  Future<void> _ler() async {
    final leitura = ++_leitura;
    final leitor = ref.read(leitorPastasProvider);
    final pastas = await Future.wait([
      for (final raiz in ref.read(arvoreProvider).raizes)
        leitor.lerMusicas(raiz.caminho),
    ]);
    if (!ref.mounted || leitura != _leitura) return;
    _indice = Indice([for (final pasta in pastas) ...pasta.itens]);
    _houveFalha = pastas.any((pasta) => pasta.houveFalha);
    if (state.ativa) _procurar(state.termo);
  }
}
