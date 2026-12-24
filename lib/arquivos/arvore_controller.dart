import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../preferencias/preferencias.dart';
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
  bool _atualizando = false;

  /// Última leitura de cada pasta já aberta, inclusive a raiz.
  final _leituras = <String, ResultadoLeitura>{};
  final _abertas = <String>{};

  /// Muda a cada troca de pasta principal, para descartar leituras da anterior.
  int _geracao = 0;

  /// Número da leitura mais recente de cada pasta, para uma resposta atrasada
  /// não cobrir uma mais nova.
  final _pedidos = <String, int>{};
  int _ultimoPedido = 0;

  @override
  EstadoArvore build() {
    final ultima = ref.read(preferenciasProvider).ultimaPasta;
    if (ultima != null) {
      _raiz = ultima;
      _situacao = SituacaoRaiz.carregando;
      Future.microtask(() => abrirRaiz(ultima));
    }
    return _montarEstado();
  }

  /// Abre [caminho] como pasta principal. Se der certo, ela é a que volta na
  /// próxima abertura do aplicativo.
  Future<void> abrirRaiz(String caminho) async {
    if (!ref.mounted) return;
    _geracao++;
    _leituras.clear();
    _abertas.clear();
    _pedidos.clear();
    _raiz = caminho;
    _situacao = SituacaoRaiz.carregando;
    _selecionado = null;
    _atualizando = false;
    _emitir();

    if (!await _ler([caminho])) return;
    _conferirRaiz();
    _emitir();
    if (_situacao == SituacaoRaiz.pronta) {
      await ref.read(preferenciasProvider).salvarUltimaPasta(caminho);
    }
  }

  Future<void> tentarDeNovo() async {
    final raiz = _raiz;
    if (raiz != null) await abrirRaiz(raiz);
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
    if (await _ler([caminho])) _emitir();
  }

  void selecionar(String caminho) {
    _selecionado = caminho;
    _emitir();
  }

  /// Lê de novo a raiz e as pastas abertas, sem fechar nada.
  Future<void> atualizar() async {
    final raiz = _raiz;
    if (raiz == null || _atualizando || _situacao != SituacaoRaiz.pronta) {
      return;
    }
    _atualizando = true;
    _emitir();
    if (!await _ler([raiz, ..._abertas])) return;

    _atualizando = false;
    _abertas.removeWhere((caminho) {
      final leitura = _leituras[caminho];
      return leitura is FalhaLeitura && leitura.motivo == MotivoFalha.naoExiste;
    });
    _conferirRaiz();
    _emitir();
  }

  /// Devolve false se a pasta principal mudou durante a leitura; nesse caso,
  /// quem chamou não deve mexer em mais nada.
  Future<bool> _ler(List<String> caminhos) async {
    final geracao = _geracao;
    final pedido = ++_ultimoPedido;
    for (final caminho in caminhos) {
      _pedidos[caminho] = pedido;
    }
    final resultados = await ref.read(leitorPastasProvider).ler(caminhos);
    if (!ref.mounted || geracao != _geracao) return false;
    resultados.forEach((caminho, resultado) {
      if (_pedidos[caminho] == pedido) _leituras[caminho] = resultado;
    });
    return true;
  }

  void _conferirRaiz() {
    _situacao = _leituras[_raiz] is FalhaLeitura
        ? SituacaoRaiz.indisponivel
        : SituacaoRaiz.pronta;
  }

  void _emitir() => state = _montarEstado();

  EstadoArvore _montarEstado() {
    final leituraRaiz = _leituras[_raiz];
    return EstadoArvore(
      situacao: _situacao,
      raiz: _raiz,
      falha: leituraRaiz is FalhaLeitura ? leituraRaiz.motivo : null,
      linhas: [
        if (_situacao == SituacaoRaiz.pronta) ..._linhasDe(leituraRaiz, 0),
      ],
      selecionado: _selecionado,
      atualizando: _atualizando,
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
