import 'dart:async';

import 'package:app_music/arquivos/item_arquivo.dart';
import 'package:app_music/arquivos/leitor_pastas.dart';

/// Disco de mentira: nomes terminados em "/" são pastas.
class LeitorFalso implements LeitorPastas {
  LeitorFalso(this.pastas);

  final Map<String, List<String>> pastas;
  final lidas = <String>[];

  /// Enquanto houver uma espera para a pasta, a leitura dela não termina.
  final esperas = <String, Completer<void>>{};

  /// O mesmo para [lerMusicas], e as pastas pedidas a ela.
  Completer<void>? esperaDasMusicas;
  final musicasLidas = <String>[];

  @override
  Future<Map<String, ResultadoLeitura>> ler(List<String> caminhos) async {
    lidas.addAll(caminhos);
    final resultados = {for (final c in caminhos) c: _ler(c)};
    for (final c in caminhos) {
      await esperas[c]?.future;
    }
    return resultados;
  }

  @override
  Future<MusicasDaPasta> lerMusicas(String caminho) async {
    musicasLidas.add(caminho);
    final musicas = _musicasDe(caminho);
    await esperaDasMusicas?.future;
    return musicas;
  }

  MusicasDaPasta _musicasDe(String caminho) {
    switch (_ler(caminho)) {
      case FalhaLeitura():
        return const MusicasDaPasta([], houveFalha: true);
      case PastaLida(:final itens):
        final dentro = [
          for (final item in itens)
            item.ehPasta ? _musicasDe(item.caminho) : MusicasDaPasta([item]),
        ];
        return MusicasDaPasta([
          for (final d in dentro) ...d.itens,
        ], houveFalha: dentro.any((d) => d.houveFalha));
    }
  }

  ResultadoLeitura _ler(String caminho) {
    final nomes = pastas[caminho];
    if (nomes == null) return const FalhaLeitura(MotivoFalha.naoExiste);
    return PastaLida([
      for (final nome in nomes)
        if (nome.endsWith('/'))
          _item(caminho, nome.substring(0, nome.length - 1), TipoItem.pasta)
        else
          _item(
            caminho,
            nome,
            nome.endsWith('.mp4') ? TipoItem.video : TipoItem.musica,
          ),
    ]);
  }

  ItemArquivo _item(String pasta, String nome, TipoItem tipo) =>
      ItemArquivo(caminho: '$pasta/$nome', nome: nome, tipo: tipo);
}
