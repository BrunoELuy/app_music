import 'package:flutter/material.dart';

import '../../arquivos/item_arquivo.dart';
import '../../arquivos/nomes.dart';
import '../textos.dart';

/// Pergunta o nome novo de [item]. Devolve o nome já com a extensão, ou null se
/// a pessoa cancelar ou não mudar nada.
Future<String?> perguntarNome(BuildContext context, ItemArquivo item) =>
    showDialog<String>(
      context: context,
      builder: (context) => _DialogoNome(item),
    );

class _DialogoNome extends StatefulWidget {
  const _DialogoNome(this.item);

  final ItemArquivo item;

  @override
  State<_DialogoNome> createState() => _DialogoNomeState();
}

class _DialogoNomeState extends State<_DialogoNome> {
  late final (String, String) _partes = separarExtensao(
    widget.item.nome,
    ehPasta: widget.item.ehPasta,
  );
  late final _texto = TextEditingController(text: _partes.$1)
    ..selection = TextSelection(baseOffset: 0, extentOffset: _partes.$1.length);
  ProblemaNome? _problema;

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  void _confirmar() {
    final (antes, extensao) = _partes;
    // O teclado do celular costuma deixar um espaço no final.
    final nome = _texto.text.trim();
    if (nome == antes) return Navigator.of(context).pop();
    final problema = problemaNoNome(nome, extensao: extensao);
    if (problema != null) {
      setState(() => _problema = problema);
      return;
    }
    Navigator.of(context).pop('$nome$extensao');
  }

  @override
  Widget build(BuildContext context) {
    const letra = TextStyle(fontSize: 18);
    final problema = _problema;
    return AlertDialog(
      scrollable: true,
      title: const Text('Renomear'),
      content: TextField(
        controller: _texto,
        autofocus: true,
        style: letra,
        textInputAction: TextInputAction.done,
        // Sem isto, confirmar um nome inválido fecharia o teclado.
        onEditingComplete: _confirmar,
        onChanged: (_) {
          if (_problema != null) setState(() => _problema = null);
        },
        decoration: InputDecoration(
          border: const OutlineInputBorder(),
          suffixText: _partes.$2,
          errorText: problema == null ? null : textoProblemaNome(problema),
          errorMaxLines: 4,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar', style: letra),
        ),
        FilledButton(
          onPressed: _confirmar,
          child: const Text('Renomear', style: letra),
        ),
      ],
    );
  }
}
