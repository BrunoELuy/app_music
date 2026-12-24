import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../arquivos/arvore_controller.dart';
import 'avisos.dart';

/// Abre a janela do sistema para escolher uma pasta. Null se a pessoa cancelar.
typedef SeletorPasta =
    Future<String?> Function(String? pastaInicial, {required String botao});

final seletorPastaProvider = Provider<SeletorPasta>(
  (ref) =>
      (pastaInicial, {required botao}) => getDirectoryPath(
        initialDirectory: pastaInicial,
        confirmButtonText: botao,
      ),
);

/// Chama [seletor] e avisa se a janela não abrir.
Future<String?> escolherPasta(
  ScaffoldMessengerState mensagens,
  SeletorPasta seletor, {
  required String? pastaInicial,
  required String botao,
}) async {
  try {
    return await seletor(pastaInicial, botao: botao);
  } catch (erro) {
    debugPrint('Falha ao abrir o seletor de pastas: $erro');
    mostrarAviso(
      mensagens,
      'Não foi possível abrir a janela de pastas. '
      'Feche o aplicativo, abra de novo e tente outra vez.',
    );
    return null;
  }
}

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
    final pasta = await escolherPasta(
      mensagens,
      ref.read(seletorPastaProvider),
      pastaInicial: ref.read(arvoreProvider).raiz,
      botao: 'Selecionar pasta',
    );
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
