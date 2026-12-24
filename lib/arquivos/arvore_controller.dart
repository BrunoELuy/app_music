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
  String? _selecionado;

  /// Última leitura de cada pasta já aberta, inclusive a raiz.
  final _leituras = <String, ResultadoLeitura>{};
  final _abertas = <String>{};

  @override
  EstadoArvore build() => _montarEstado();

  /// Abre [caminho] como pasta principal.
  Future<void> abrirRaiz(String caminho) async {
    _leituras.clear();
    _abertas.clear();
    _raiz = caminho;
    _situacao = SituacaoRaiz.carregando;
    _selecionado = null;
    _emitir();

    await _ler([caminho]);
    _situacao = SituacaoRaiz.pronta;
    _emitir();
  }

  Future<void> alternarPasta(String caminho) async {
    _selecionado = caminho;
    if (_abertas.remove(caminho)) {
      _emitir();
      return;
    }
    _abertas.add(caminho);
    // Se a pasta já foi lida antes, o conteúdo conhecido aparece na hora
    // enquanto o disco é conferido.
    _emitir();
    await _ler([caminho]);
    _emitir();
  }

  void selecionar(String caminho) {
    _selecionado = caminho;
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
      selecionado: _selecionado,
    );
  }

  Iterable<LinhaArvore> _linhasDe(
    ResultadoLeitura? leitura,
    int profundidade,
  ) sync* {
    switch (leitura) {
      case null:
        return;
      case FalhaLeitura(:final motivo):
        yield LinhaFalha(motivo, profundidade);
      case PastaLida(itens: []):
        yield LinhaPastaVazia(profundidade);
      case PastaLida(:final itens):
        for (final ItemArquivo item in itens) {
          final aberta = item.ehPasta && _abertas.contains(item.caminho);
          final conteudo = aberta ? _leituras[item.caminho] : null;
          yield LinhaItem(
            item,
            profundidade,
            aberta: aberta,
            lendo: aberta && conteudo == null,
          );
          if (conteudo != null) yield* _linhasDe(conteudo, profundidade + 1);
        }
    }
  }
}
