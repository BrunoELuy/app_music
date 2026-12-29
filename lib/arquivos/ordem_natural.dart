import 'simplificar.dart';

/// Ordem natural de nomes: "2" vem antes de "10", sem diferenciar maiúsculas
/// nem acentos ("Água" fica junto do A).
class ChaveNatural implements Comparable<ChaveNatural> {
  ChaveNatural(this.nome) : _partes = _separar(nome);

  final String nome;
  final List<_Parte> _partes;

  static final _numeroOuTexto = RegExp(r'[0-9]+|[^0-9]+');
  static final _zerosAEsquerda = RegExp(r'^0+(?=[0-9])');

  static List<_Parte> _separar(String nome) => [
    for (final trecho in _numeroOuTexto.allMatches(simplificar(nome)))
      _Parte(trecho[0]!),
  ];

  @override
  int compareTo(ChaveNatural outra) {
    final total = _partes.length < outra._partes.length
        ? _partes.length
        : outra._partes.length;
    for (var i = 0; i < total; i++) {
      final resultado = _partes[i].compareTo(outra._partes[i]);
      if (resultado != 0) return resultado;
    }
    final porTamanho = _partes.length.compareTo(outra._partes.length);
    // O desempate pelo nome original mantém a ordem sempre igual.
    return porTamanho != 0 ? porTamanho : nome.compareTo(outra.nome);
  }
}

class _Parte implements Comparable<_Parte> {
  _Parte(String trecho)
    : numero = _ehDigito(trecho.codeUnitAt(0)),
      texto = _ehDigito(trecho.codeUnitAt(0))
          ? trecho.replaceFirst(ChaveNatural._zerosAEsquerda, '')
          : trecho;

  final bool numero;
  final String texto;

  static bool _ehDigito(int codigo) => codigo >= 0x30 && codigo <= 0x39;

  @override
  int compareTo(_Parte outra) {
    if (numero != outra.numero) return numero ? -1 : 1;
    // Comparar pelo tamanho evita estourar o limite de int em nomes com
    // sequências enormes de dígitos.
    if (numero && texto.length != outra.texto.length) {
      return texto.length.compareTo(outra.texto.length);
    }
    return texto.compareTo(outra.texto);
  }
}
