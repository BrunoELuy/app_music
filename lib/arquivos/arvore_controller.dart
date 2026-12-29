import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../preferencias/preferencias.dart';
import 'caminhos.dart';
import 'estado_arvore.dart';
import 'item_arquivo.dart';
import 'leitor_pastas.dart';

final leitorPastasProvider = Provider<LeitorPastas>(
  (ref) => const LeitorPastasDisco(),
);

final arvoreProvider = NotifierProvider<ArvoreController, EstadoArvore>(
  ArvoreController.new,
);

enum ResultadoLocalizar {
  achou,

  /// O item está fora da pasta principal aberta.
  outraPasta,

  /// O item não existe mais no lugar onde estava.
  sumiu,

  /// Outra pasta principal foi aberta no meio da busca.
  cancelado,
}

class ArvoreController extends Notifier<EstadoArvore> {
  List<PastaPrincipal> _raizes = const [];
  SituacaoRaiz _situacao = SituacaoRaiz.nenhuma;
  String? _selecionado;
  bool _atualizando = false;
  Destaque? _destaque;
  int _conferida = 0;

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
      _raizes = [_unica(ultima)];
      _situacao = SituacaoRaiz.carregando;
      Future.microtask(() => abrirRaiz(ultima));
    }
    return _montarEstado();
  }

  /// Abre [caminho] como pasta principal. Se der certo, ela é a que volta na
  /// próxima abertura do aplicativo.
  Future<void> abrirRaiz(String caminho) async {
    if (await _abrir([_unica(caminho)]) && _situacao == SituacaoRaiz.pronta) {
      await ref.read(preferenciasProvider).salvarUltimaPasta(caminho);
    }
  }

  /// Abre as pastas principais do celular. Se já são as que estão abertas, só
  /// confere o que mudou nelas.
  Future<void> abrirRaizes(List<PastaPrincipal> raizes) async {
    if (listEquals(raizes, _raizes) && _situacao == SituacaoRaiz.pronta) {
      return atualizar();
    }
    await _abrir(raizes);
  }

  PastaPrincipal _unica(String caminho) =>
      PastaPrincipal(caminho, nome: p.basename(caminho));

  /// Devolve false se outra pasta principal foi aberta no meio.
  Future<bool> _abrir(List<PastaPrincipal> raizes) async {
    if (!ref.mounted) return false;
    _geracao++;
    _leituras.clear();
    _abertas.clear();
    _pedidos.clear();
    if (raizes.length > 1) _abertas.addAll(raizes.map((r) => r.caminho));
    _raizes = raizes;
    _situacao = SituacaoRaiz.carregando;
    _selecionado = null;
    _destaque = null;
    _atualizando = false;
    _emitir();

    if (!await _ler([for (final r in raizes) r.caminho])) return false;
    _conferirRaizes();
    _conferida++;
    _emitir();
    return true;
  }

  Future<void> tentarDeNovo() async {
    if (_raizes.isNotEmpty) await _abrir(_raizes);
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

  /// Abre sem mudar a seleção e sem fechar, se já estiver aberta.
  Future<void> abrirPasta(String caminho) async {
    if (!_abertas.add(caminho)) return;
    _emitir();
    if (await _ler([caminho])) _emitir();
  }

  void selecionar(String caminho) {
    _selecionado = caminho;
    _emitir();
  }

  /// Abre as pastas que levam até [caminho], seleciona o item e pede para a
  /// tela rolar até ele.
  Future<ResultadoLocalizar> localizar(String caminho) async {
    final raiz = _raizDe(caminho);
    if (raiz == null || _situacao != SituacaoRaiz.pronta) {
      return ResultadoLocalizar.outraPasta;
    }
    final aAbrir = [if (_raizes.length > 1) raiz];
    var pasta = raiz;
    for (final parte in p.split(p.relative(caminho, from: raiz))) {
      if (!await _ler([pasta])) return ResultadoLocalizar.cancelado;
      final item = _itemChamado(parte, _leituras[pasta]);
      if (item == null) {
        _emitir();
        return ResultadoLocalizar.sumiu;
      }
      if (pasta != raiz) aAbrir.add(pasta);
      pasta = item.caminho;
    }
    _abertas.addAll(aAbrir);
    _selecionado = pasta;
    _destaque = Destaque(pasta);
    _emitir();
    return ResultadoLocalizar.achou;
  }

  /// A pasta principal em que [caminho] está.
  String? _raizDe(String caminho) {
    for (final raiz in _raizes) {
      if (p.isWithin(raiz.caminho, caminho)) return raiz.caminho;
    }
    return null;
  }

  ItemArquivo? _itemChamado(String nome, ResultadoLeitura? leitura) {
    if (leitura is! PastaLida) return null;
    for (final item in leitura.itens) {
      if (p.equals(item.nome, nome)) return item;
    }
    return null;
  }

  /// Mostra o resultado de [de] ter passado a ser [para]. As pastas que estavam
  /// abertas continuam abertas no lugar novo.
  Future<void> mudouDeLugar(String de, String para) async {
    if (_situacao != SituacaoRaiz.pronta) return;
    String? conhecida(String pasta) {
      for (final lida in _leituras.keys) {
        if (p.equals(lida, pasta)) return lida;
      }
      return null;
    }

    final origem = conhecida(p.dirname(de));
    final destino = conhecida(p.dirname(para));
    // O mesmo caminho pode ter sido escrito de outro jeito pela janela do
    // sistema; na árvore vale o jeito dela.
    final novo = destino == null ? para : p.join(destino, p.basename(para));
    if (!await _ler([?origem, if (destino != origem) ?destino])) return;

    final abertas = {
      for (final pasta in _abertas) depoisDaMudanca(pasta, de, novo),
    }..removeWhere((pasta) => !_ehRaiz(pasta) && _raizDe(pasta) == null);
    _abertas
      ..clear()
      ..addAll(abertas);
    _leituras.removeWhere((pasta, _) => estaEm(de, pasta));
    final selecionado = _selecionado;
    if (selecionado != null && estaEm(de, selecionado)) {
      _selecionado = depoisDaMudanca(selecionado, de, novo);
      _destaque = Destaque(_selecionado!);
    }
    final aLer = [
      for (final pasta in abertas)
        if (!_leituras.containsKey(pasta)) pasta,
    ];
    if (aLer.isNotEmpty && !await _ler(aLer)) return;
    _conferida++;
    _emitir();
  }

  /// Lê de novo a raiz e as pastas abertas, sem fechar nada.
  Future<void> atualizar() async {
    if (_atualizando || _situacao != SituacaoRaiz.pronta) return;
    _atualizando = true;
    _emitir();
    if (!await _ler({..._raizes.map((r) => r.caminho), ..._abertas}.toList())) {
      return;
    }

    _atualizando = false;
    _abertas.removeWhere((caminho) {
      final leitura = _leituras[caminho];
      return !_ehRaiz(caminho) &&
          leitura is FalhaLeitura &&
          leitura.motivo == MotivoFalha.naoExiste;
    });
    _conferirRaizes();
    _conferida++;
    _emitir();
  }

  bool _ehRaiz(String caminho) => _raizes.any((r) => r.caminho == caminho);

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

  /// Com duas, uma basta: tirar o cartão não esconde as músicas do celular.
  void _conferirRaizes() {
    _situacao = _raizes.every((r) => _leituras[r.caminho] is FalhaLeitura)
        ? SituacaoRaiz.indisponivel
        : SituacaoRaiz.pronta;
  }

  void _emitir() => state = _montarEstado();

  EstadoArvore _montarEstado() {
    final primeira = _raizes.isEmpty ? null : _leituras[_raizes[0].caminho];
    return EstadoArvore(
      situacao: _situacao,
      raizes: _raizes,
      falha: primeira is FalhaLeitura ? primeira.motivo : null,
      linhas: [
        if (_situacao == SituacaoRaiz.pronta)
          if (_raizes.length == 1)
            ..._linhasDe(primeira, 0)
          else
            for (final raiz in _raizes)
              ..._linhasDoItem(
                ItemArquivo(
                  caminho: raiz.caminho,
                  nome: raiz.nome,
                  tipo: TipoItem.pasta,
                ),
                0,
                principal: true,
              ),
      ],
      selecionado: _selecionado,
      atualizando: _atualizando,
      destaque: _destaque,
      conferida: _conferida,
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
          yield* _linhasDoItem(item, profundidade);
        }
    }
  }

  Iterable<LinhaArvore> _linhasDoItem(
    ItemArquivo item,
    int profundidade, {
    bool principal = false,
  }) sync* {
    final aberta = item.ehPasta && _abertas.contains(item.caminho);
    final conteudo = aberta ? _leituras[item.caminho] : null;
    yield LinhaItem(
      item,
      profundidade,
      aberta: aberta,
      lendo: aberta && conteudo == null,
      principal: principal,
    );
    if (conteudo != null) yield* _linhasDe(conteudo, profundidade + 1);
  }
}
