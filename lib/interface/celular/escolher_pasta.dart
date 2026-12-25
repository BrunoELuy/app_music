import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../arquivos/arvore_controller.dart';
import '../../arquivos/estado_arvore.dart';
import '../../arquivos/item_arquivo.dart';
import '../../arquivos/leitor_pastas.dart';
import '../textos.dart';

/// Mostra as pastas de música para a pessoa escolher aonde levar [item].
/// Devolve null se ela desistir.
Future<String?> escolherPastaNoCelular(
  BuildContext context,
  ItemArquivo item,
) => Navigator.of(
  context,
).push(MaterialPageRoute<String>(builder: (_) => _EscolherPasta(item)));

class _EscolherPasta extends ConsumerStatefulWidget {
  const _EscolherPasta(this.item);

  final ItemArquivo item;

  @override
  ConsumerState<_EscolherPasta> createState() => _EscolherPastaState();
}

class _EscolherPastaState extends ConsumerState<_EscolherPasta> {
  late final List<PastaPrincipal> _raizes = ref.read(arvoreProvider).raizes;
  late final String _origem = p.dirname(widget.item.caminho);

  /// Null é a lista com o celular e o cartão.
  String? _pasta;
  ResultadoLeitura? _leitura;

  @override
  void initState() {
    super.initState();
    _abrir(_origem);
  }

  Future<void> _abrir(String? pasta) async {
    setState(() {
      _pasta = pasta;
      _leitura = null;
    });
    if (pasta == null) return;
    final lidas = await ref.read(leitorPastasProvider).ler([pasta]);
    if (mounted && _pasta == pasta) setState(() => _leitura = lidas[pasta]);
  }

  PastaPrincipal? _raiz(String pasta) =>
      _raizes.where((r) => r.caminho == pasta).firstOrNull;

  String _nome(String? pasta) => pasta == null
      ? 'Onde estão as músicas'
      : _raiz(pasta)?.nome ?? p.basename(pasta);

  @override
  Widget build(BuildContext context) {
    final pasta = _pasta;
    final ehRaiz = pasta != null && _raiz(pasta) != null;
    final podeSubir = pasta != null && (!ehRaiz || _raizes.length > 1);
    final acima = !podeSubir || ehRaiz ? null : p.dirname(pasta);
    return Scaffold(
      appBar: AppBar(
        title: Text('Mover "${widget.item.nome}"'),
        leading: IconButton(
          tooltip: 'Cancelar',
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Text(
              _nome(pasta),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
          ),
          if (podeSubir)
            _LinhaPasta(
              icone: Icons.arrow_back,
              nome: 'Voltar para "${_nome(acima)}"',
              aoTocar: () => _abrir(acima),
            ),
          const Divider(height: 1),
          Expanded(child: _lista(pasta)),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton(
            onPressed: pasta == null || p.equals(pasta, _origem)
                ? null
                : () => Navigator.of(context).pop(pasta),
            style: FilledButton.styleFrom(
              textStyle: const TextStyle(fontSize: 20),
              minimumSize: const Size.fromHeight(56),
            ),
            child: Text(
              pasta != null && p.equals(pasta, _origem)
                  ? 'Já está nesta pasta'
                  : 'Mover para cá',
            ),
          ),
        ),
      ),
    );
  }

  Widget _lista(String? pasta) {
    if (pasta == null) {
      return ListView(
        children: [
          for (final raiz in _raizes)
            _LinhaPasta(nome: raiz.nome, aoTocar: () => _abrir(raiz.caminho)),
        ],
      );
    }
    switch (_leitura) {
      case null:
        return const SizedBox.shrink();
      case FalhaLeitura(:final motivo):
        return _Aviso(textoFalhaNaLinha(motivo));
      case PastaLida(:final itens):
        final pastas = [
          for (final item in itens)
            // Uma pasta não pode ir para dentro dela mesma.
            if (item.ehPasta && item.caminho != widget.item.caminho) item,
        ];
        if (pastas.isEmpty) return const _Aviso('Não há outras pastas aqui.');
        return ListView.builder(
          itemCount: pastas.length,
          itemBuilder: (_, i) => _LinhaPasta(
            nome: pastas[i].nome,
            aoTocar: () => _abrir(pastas[i].caminho),
          ),
        );
    }
  }
}

class _LinhaPasta extends StatelessWidget {
  const _LinhaPasta({
    required this.nome,
    required this.aoTocar,
    this.icone = Icons.folder,
  });

  final IconData icone;
  final String nome;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) => ListTile(
    minTileHeight: 56,
    leading: Icon(
      icone,
      color: icone == Icons.folder ? const Color(0xFFE0A030) : null,
    ),
    title: Text(
      nome,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(fontSize: 18),
    ),
    onTap: aoTocar,
  );
}

class _Aviso extends StatelessWidget {
  const _Aviso(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Text(texto, style: const TextStyle(fontSize: 18)),
  );
}
