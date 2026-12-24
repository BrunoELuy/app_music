import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../arquivos/arvore_controller.dart';

/// Abre a janela do sistema para escolher uma pasta. Null se a pessoa cancelar.
typedef SeletorPasta = Future<String?> Function(String? pastaInicial);

final seletorPastaProvider = Provider<SeletorPasta>(
  (ref) =>
      (pastaInicial) => getDirectoryPath(
        initialDirectory: pastaInicial,
        confirmButtonText: 'Selecionar pasta',
      ),
);

class BotaoSelecionarPasta extends ConsumerStatefulWidget {
  const BotaoSelecionarPasta({
    super.key,
    this.texto = 'Selecionar pasta',
    this.grande = false,
  });

  final String texto;
  final bool grande;

  @override
  ConsumerState<BotaoSelecionarPasta> createState() =>
      _BotaoSelecionarPastaState();
}

class _BotaoSelecionarPastaState extends ConsumerState<BotaoSelecionarPasta> {
  bool _escolhendo = false;

  Future<void> _escolher() async {
    final mensagens = ScaffoldMessenger.of(context);
    final arvore = ref.read(arvoreProvider.notifier);
    setState(() => _escolhendo = true);
    String? pasta;
    try {
      pasta = await ref.read(seletorPastaProvider)(
        ref.read(arvoreProvider).raiz,
      );
    } catch (erro) {
      debugPrint('Falha ao abrir o seletor de pastas: $erro');
      mensagens.showSnackBar(
        const SnackBar(
          content: Text(
            'Não foi possível abrir a janela de pastas. '
            'Feche o aplicativo, abra de novo e tente outra vez.',
            style: TextStyle(fontSize: 16),
          ),
        ),
      );
    }
    if (mounted) setState(() => _escolhendo = false);
    if (pasta != null) await arvore.abrirRaiz(pasta);
  }

  @override
  Widget build(BuildContext context) {
    final grande = widget.grande;
    return FilledButton.icon(
      onPressed: _escolhendo ? null : _escolher,
      icon: Icon(Icons.folder_open, size: grande ? 32 : 22),
      label: Text(widget.texto, maxLines: 1, overflow: TextOverflow.ellipsis),
      style: FilledButton.styleFrom(
        textStyle: TextStyle(fontSize: grande ? 22 : 16),
        padding: grande
            ? const EdgeInsets.symmetric(horizontal: 36, vertical: 24)
            : const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      ),
    );
  }
}
