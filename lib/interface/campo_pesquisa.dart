import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../pesquisa/pesquisa_controller.dart';
import 'aba.dart';

/// Barra de pesquisa, em cima da árvore.
class CampoPesquisa extends ConsumerStatefulWidget {
  const CampoPesquisa({super.key});

  @override
  ConsumerState<CampoPesquisa> createState() => _CampoPesquisaState();
}

class _CampoPesquisaState extends ConsumerState<CampoPesquisa> {
  // O texto fica no estado da pesquisa, porque a janela pode trocar de layout.
  late final _texto = TextEditingController(
    text: ref.read(pesquisaProvider).texto,
  );
  final _foco = FocusNode();

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_aoTeclar);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_aoTeclar);
    _texto.dispose();
    _foco.dispose();
    super.dispose();
  }

  /// Ctrl+F vale na tela toda.
  bool _aoTeclar(KeyEvent tecla) {
    if (tecla is! KeyDownEvent ||
        tecla.logicalKey != LogicalKeyboardKey.keyF ||
        !HardwareKeyboard.instance.isControlPressed ||
        !(ModalRoute.isCurrentOf(context) ?? true)) {
      return false;
    }
    _comecar();
    return true;
  }

  Future<void> _comecar() async {
    ref.read(abaProvider.notifier).abrir(Aba.pastas);
    // Enquanto a tela Pastas está escondida, o campo não recebe o teclado.
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    _foco.requestFocus();
    _texto.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _texto.text.length,
    );
  }

  @override
  Widget build(BuildContext context) {
    final pesquisa = ref.read(pesquisaProvider.notifier);
    ref.listen(pesquisaProvider.select((e) => e.texto), (_, texto) {
      if (texto != _texto.text) _texto.text = texto;
    });
    final vazio = ref.watch(pesquisaProvider.select((e) => e.texto.isEmpty));

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape): () {
            pesquisa.limpar();
            _foco.unfocus();
          },
        },
        child: TextField(
          controller: _texto,
          focusNode: _foco,
          onChanged: pesquisa.digitar,
          // Também com o dedo, para o teclado não cobrir o que a pessoa achou.
          onTapOutside: (_) => _foco.unfocus(),
          textInputAction: TextInputAction.search,
          autocorrect: false,
          style: const TextStyle(fontSize: 17),
          decoration: InputDecoration(
            isDense: true,
            hintText: 'Pesquisar música',
            border: const OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(8)),
            ),
            prefixIcon: const Icon(Icons.search),
            suffixIcon: vazio
                ? null
                : IconButton(
                    tooltip: 'Limpar pesquisa',
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      pesquisa.limpar();
                      _foco.requestFocus();
                    },
                  ),
          ),
        ),
      ),
    );
  }
}
