import 'dart:ffi';

import 'package:ffi/ffi.dart';

import 'caminhos.dart';

// Chamadas diretas ao Windows: o rename do Dart substitui o arquivo que já
// estiver no destino, e aqui isso não pode acontecer nunca.
final _kernel32 = DynamicLibrary.open('kernel32.dll');

final _mover = _kernel32
    .lookupFunction<
      Int32 Function(Pointer<Utf16>, Pointer<Utf16>, Uint32),
      int Function(Pointer<Utf16>, Pointer<Utf16>, int)
    >('MoveFileExW', isLeaf: true);

final _ultimoErro = _kernel32.lookupFunction<Uint32 Function(), int Function()>(
  'GetLastError',
  isLeaf: true,
);

final _atributos = _kernel32
    .lookupFunction<
      Int32 Function(Pointer<Utf16>, Uint32),
      int Function(Pointer<Utf16>, int)
    >('SetFileAttributesW', isLeaf: true);

/// Renomeia ou move dentro do mesmo disco. Devolve null se deu certo ou o código
/// de erro do Windows, que o Dart às vezes zera antes de podermos ler. Se já
/// existir algo em [para], é erro e nada muda.
int? renomearNoWindows(String de, String para) => using((memoria) {
  final origem = caminhoDoSistema(de).toNativeUtf16(allocator: memoria);
  final destino = caminhoDoSistema(para).toNativeUtf16(allocator: memoria);
  // Deixa a segunda chamada preparada: procurá-la depois da falha apagaria o
  // código do erro.
  final ultimoErro = _ultimoErro..call();
  // Sem nenhuma opção: nem substituir, nem copiar para outro disco.
  final deuCerto = _mover(origem, destino, 0) != 0;
  return deuCerto ? null : ultimoErro();
});

/// Tira o "somente leitura", que impediria de apagar o original já copiado.
void liberarParaApagar(String caminho) => using((memoria) {
  const normal = 0x80;
  _atributos(
    caminhoDoSistema(caminho).toNativeUtf16(allocator: memoria),
    normal,
  );
});
