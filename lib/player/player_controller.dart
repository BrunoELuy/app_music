import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../arquivos/caminhos.dart';
import '../arquivos/item_arquivo.dart';
import '../preferencias/preferencias.dart';
import 'estado_player.dart';
import 'motor.dart';
import 'motor_media_kit.dart';

final motorProvider = Provider<Motor>((ref) {
  final motor = MotorMediaKit();
  ref.onDispose(motor.encerrar);
  return motor;
});

final playerProvider = NotifierProvider<PlayerController, EstadoPlayer>(
  PlayerController.new,
);

/// Depois deste ponto, "Anterior" volta ao início da faixa em vez de trocar.
const _limiteAnterior = Duration(seconds: 3);

class PlayerController extends Notifier<EstadoPlayer> {
  int _ultimoId = 0;

  /// Número da última faixa aberta, para ignorar o resultado das anteriores.
  int _abertura = 0;

  bool _gravando = false;
  bool _gravarDeNovo = false;

  Motor get _motor => ref.read(motorProvider);

  /// Volta com a fila, a faixa e o volume da última vez, em pausa.
  @override
  EstadoPlayer build() {
    final fim = _motor.terminou.listen((_) => _aoTerminar());
    ref.onDispose(fim.cancel);

    final preferencias = ref.read(preferenciasProvider);
    final volume = (preferencias.volume ?? 100).clamp(0.0, 100.0);
    _motor.definirVolume(volume);

    final fila = [
      for (final caminho in preferencias.fila) _novaFaixa(_itemEm(caminho)),
    ];
    final faixa = preferencias.faixaAtual;
    final idAtual = faixa != null && faixa >= 0 && faixa < fila.length
        ? fila[faixa].id
        : null;
    if (idAtual != null) {
      Future.microtask(() {
        if (ref.mounted && _abertura == 0) _abrir(idAtual, tocar: false);
      });
    }
    return EstadoPlayer(fila: fila, idAtual: idAtual, volume: volume);
  }

  // Fila

  /// Coloca [item] logo depois da faixa atual e toca.
  Future<void> tocarAgora(ItemArquivo item) async {
    // Um clique duplo não pode colocar a mesma música duas vezes.
    final atual = state.atual;
    if (atual != null && atual.item.caminho == item.caminho) {
      return tocarFaixa(atual.id);
    }
    final faixa = _novaFaixa(item);
    _inserir(state.indiceAtual + 1, [faixa]);
    await _abrir(faixa.id, tocar: true);
  }

  void tocarASeguir(ItemArquivo item) {
    final semAtual = state.idAtual == null;
    final faixa = _novaFaixa(item);
    _inserir(state.indiceAtual + 1, [faixa]);
    if (semAtual) _abrir(faixa.id, tocar: false);
  }

  void adicionar(List<ItemArquivo> itens) {
    if (itens.isEmpty) return;
    final semAtual = state.idAtual == null;
    final faixas = [for (final item in itens) _novaFaixa(item)];
    _inserir(state.fila.length, faixas);
    // Já deixa a primeira pronta para o botão de tocar.
    if (semAtual) _abrir(faixas.first.id, tocar: false);
  }

  /// Tira da fila sem mexer no arquivo. Se era a faixa atual, segue para a
  /// próxima.
  void remover(int id) {
    final proxima = state.proxima;
    final eraAtual = state.idAtual == id;
    _mudarFila([
      for (final f in state.fila)
        if (f.id != id) f,
    ]);
    if (!eraAtual) return;
    if (proxima != null) {
      _abrir(proxima.id, tocar: state.tocando);
    } else {
      _parar();
    }
  }

  /// Esvazia a fila e para a música. Devolve o que chamar para desfazer.
  VoidCallback limpar() {
    final antes = state;
    final posicao = antes.terminou
        ? Duration.zero
        : _motor.progresso.value.posicao;
    state = state.copyWith(fila: const []);
    _parar();
    return () {
      // O que entrou na fila nesse meio tempo continua nela.
      _mudarFila([...antes.fila, ...state.fila]);
      final id = antes.idAtual;
      if (state.idAtual == null && id != null) {
        _abrir(id, tocar: antes.tocando, posicao: posicao);
      }
    };
  }

  /// [destino] é a posição final da faixa, já sem contar o lugar de onde ela
  /// saiu.
  void mover(int id, int destino) {
    final fila = [...state.fila];
    final origem = fila.indexWhere((f) => f.id == id);
    if (origem < 0) return;
    final faixa = fila.removeAt(origem);
    fila.insert(destino.clamp(0, fila.length), faixa);
    _mudarFila(fila);
  }

  void moverParaInicio(int id) => mover(id, 0);
  void moverParaFinal(int id) => mover(id, state.fila.length - 1);

  // Arquivos que mudam de nome ou de lugar

  /// A faixa atual é [caminho] ou está dentro dele.
  bool usa(String caminho) {
    final atual = state.atual;
    return atual != null && estaEm(caminho, atual.item.caminho);
  }

  /// Solta o arquivo da faixa atual, para o sistema deixar mudá-lo. Devolve o
  /// que chamar para continuar do mesmo ponto.
  Future<VoidCallback> soltar() async {
    final id = state.idAtual;
    final posicao = state.terminou
        ? Duration.zero
        : _motor.progresso.value.posicao;
    final abertura = ++_abertura;
    await _motor.parar();
    return () {
      // Se a pessoa escolheu outra faixa enquanto isso, vale a escolha dela.
      if (id == null || abertura != _abertura || state.idAtual != id) return;
      _abrir(id, tocar: state.tocando, posicao: posicao);
    };
  }

  /// Corrige a fila depois que [de] passou a ser [para]. Se for uma pasta, vale
  /// para tudo dentro dela.
  void trocarCaminho(String de, String para) {
    if (!state.fila.any((f) => estaEm(de, f.item.caminho))) return;
    _mudarFila([
      for (final f in state.fila)
        if (estaEm(de, f.item.caminho))
          FaixaFila(
            f.id,
            _itemEm(depoisDaMudanca(f.item.caminho, de, para)),
            falhou: f.falhou,
          )
        else
          f,
    ]);
  }

  // Reprodução

  Future<void> tocarFaixa(int id) async {
    final atual = state.atual;
    if (atual == null || atual.id != id || atual.falhou) {
      return _abrir(id, tocar: true);
    }
    if (state.terminou) return reiniciar();
    if (!state.tocando) await _tocar();
  }

  Future<void> alternar() async {
    final atual = state.atual;
    if (state.tocando) {
      state = state.copyWith(tocando: false);
      await _motor.pausar();
    } else if (atual == null) {
      if (state.fila.isNotEmpty) {
        await _abrir(state.fila.first.id, tocar: true);
      }
    } else if (state.terminou && state.proxima != null) {
      // Entraram músicas na fila depois que ela acabou.
      await proxima();
    } else {
      await tocarFaixa(atual.id);
    }
  }

  Future<void> proxima() async {
    final proxima = state.proxima;
    if (proxima != null) await _abrir(proxima.id, tocar: true);
  }

  Future<void> anterior() async {
    final anterior = state.anterior;
    if (anterior == null || _motor.progresso.value.posicao > _limiteAnterior) {
      await reiniciar();
    } else {
      await _abrir(anterior.id, tocar: true);
    }
  }

  Future<void> reiniciar() async {
    final atual = state.atual;
    if (atual == null) return;
    if (atual.falhou) return _abrir(atual.id, tocar: true);
    final tinhaTerminado = state.terminou;
    await _motor.irPara(Duration.zero);
    if (tinhaTerminado && state.terminou) await _tocar();
  }

  Future<void> irPara(Duration posicao) async {
    final atual = state.atual;
    if (atual == null || atual.falhou) return;
    // Parar exatamente no fim, em pausa, deixaria o player sem saber que a
    // faixa acabou.
    final ultima =
        _motor.progresso.value.duracao - const Duration(milliseconds: 500);
    if (posicao > ultima) posicao = ultima;
    if (posicao.isNegative) posicao = Duration.zero;
    state = state.copyWith(terminou: false);
    await _motor.irPara(posicao);
  }

  /// Muda o volume na hora. Quem chama grava com [gravarVolume] no fim do
  /// movimento.
  void definirVolume(double volume) {
    state = state.copyWith(volume: volume.clamp(0.0, 100.0), mudo: false);
    _motor.definirVolume(state.volume);
  }

  void gravarVolume() => _semFalhar(
    () => ref.read(preferenciasProvider).salvarVolume(state.volume),
  );

  void alternarMudo() {
    state = state.copyWith(mudo: !state.mudo);
    _motor.definirVolume(state.mudo ? 0 : state.volume);
  }

  // Interno

  ItemArquivo _itemEm(String caminho) => ItemArquivo(
    caminho: caminho,
    nome: p.basename(caminho),
    tipo: tipoDoArquivo(caminho) ?? TipoItem.musica,
  );

  FaixaFila _novaFaixa(ItemArquivo item) => FaixaFila(++_ultimoId, item);

  void _inserir(int indice, List<FaixaFila> faixas) =>
      _mudarFila([...state.fila]..insertAll(indice, faixas));

  void _mudarFila(List<FaixaFila> fila) {
    state = state.copyWith(fila: fila);
    _gravarFila();
  }

  Future<void> _tocar() async {
    state = state.copyWith(tocando: true, terminou: false);
    await _motor.tocar();
  }

  /// Fica sem faixa atual e solta o arquivo.
  void _parar() {
    _abertura++;
    state = state.copyWith(
      idAtual: () => null,
      tocando: false,
      terminou: false,
    );
    _gravarFila();
    _motor.parar();
  }

  /// Abre a faixa [id]. Se não der certo e for para tocar, segue para as
  /// próximas até uma funcionar.
  Future<void> _abrir(
    int id, {
    required bool tocar,
    Duration posicao = Duration.zero,
  }) async {
    FaixaFila? faixa = state.fila.firstWhere((f) => f.id == id);
    while (faixa != null) {
      final abertura = ++_abertura;
      final idFaixa = faixa.id;
      state = state.copyWith(
        idAtual: () => idFaixa,
        tocando: tocar,
        terminou: false,
      );
      _gravarFila();
      final abriu = await _motor.abrir(
        faixa.item.caminho,
        tocar: tocar,
        // Só vale para a faixa pedida, não para a que tocar no lugar dela.
        posicao: idFaixa == id ? posicao : Duration.zero,
      );
      if (!ref.mounted || abertura != _abertura) return;
      _marcar(idFaixa, falhou: !abriu);
      // A pessoa pode ter pausado enquanto o arquivo abria.
      if (abriu || !state.tocando) return;
      faixa = state.proxima;
    }
    state = state.copyWith(tocando: false, terminou: true);
  }

  void _marcar(int id, {required bool falhou}) {
    if (state.atual?.falhou == falhou) return;
    state = state.copyWith(
      fila: [
        for (final f in state.fila)
          f.id == id ? FaixaFila(f.id, f.item, falhou: falhou) : f,
      ],
    );
  }

  void _aoTerminar() {
    if (state.idAtual == null) return;
    if (state.proxima != null) {
      proxima();
    } else {
      state = state.copyWith(tocando: false, terminou: true);
    }
  }

  /// Grava uma vez por vez. Mudanças feitas durante a gravação entram juntas na
  /// seguinte.
  Future<void> _gravarFila() async {
    _gravarDeNovo = true;
    if (_gravando) return;
    _gravando = true;
    while (_gravarDeNovo && ref.mounted) {
      _gravarDeNovo = false;
      final atual = state.indiceAtual;
      await _semFalhar(
        () => ref.read(preferenciasProvider).salvarFila([
          for (final f in state.fila) f.item.caminho,
        ], atual < 0 ? null : atual),
      );
    }
    _gravando = false;
  }

  /// Não conseguir gravar uma preferência não pode atrapalhar a música.
  Future<void> _semFalhar(Future<void> Function() gravar) async {
    try {
      await gravar();
    } catch (erro) {
      debugPrint('Não foi possível gravar as preferências: $erro');
    }
  }
}
