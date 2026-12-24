import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'estado_arvore.dart';
import 'item_arquivo.dart';
import 'leitor_pastas.dart';

final leitorPastasProvider = Provider<LeitorPastas>(
  (ref) => const LeitorPastasDisco(),
);

final arvoreProvider = NotifierProvider<ArvoreController, EstadoArvore>(
  ArvoreController.new,
);

class ArvoreController extends Notifier<EstadoArvore> {
  String? _raiz;
  SituacaoRaiz _situacao = SituacaoRaiz.nenhuma;

  /// Última leitura de cada pasta já aberta, inclusive a raiz.
  final _leituras = <String, ResultadoLeitura>{};

  @override
  EstadoArvore build() => _montarEstado();

  /// Abre [caminho] como pasta principal.
  Future<void> abrirRaiz(String caminho) async {
    _leituras.clear();
    _raiz = caminho;
    _situacao = SituacaoRaiz.carregando;
    _emitir();

    await _ler([caminho]);
    _situacao = SituacaoRaiz.pronta;
    _emitir();
  }

  Future<void> _ler(List<String> caminhos) async {
    _leituras.addAll(await ref.read(leitorPastasProvider).ler(caminhos));
  }

  void _emitir() => state = _montarEstado();

  EstadoArvore _montarEstado() {
    final leituraRaiz = _leituras[_raiz];
    return EstadoArvore(
      situacao: _situacao,
      raiz: _raiz,
      linhas: [
        if (_situacao == SituacaoRaiz.pronta) ..._linhasDe(leituraRaiz, 0),
      ],
    );
  }

  Iterable<LinhaArvore> _linhasDe(
    ResultadoLeitura? leitura,
    int profundidade,
  ) sync* {
    switch (leitura) {
      case null:
        return;
      case FalhaLeitura():
        return;
      case PastaLida(:final itens):
        for (final ItemArquivo item in itens) {
          yield LinhaItem(item, profundidade);
        }
    }
  }
}
