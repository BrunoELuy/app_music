import 'package:app_music/arquivos/aparelho.dart';

/// Celular de mentira.
class AparelhoFalso implements Aparelho {
  AparelhoFalso({this.liberado = true, this.pastas = const []});

  bool liberado;
  List<PastaDeMusica> pastas;
  int pedidos = 0;
  int minimizado = 0;
  final avisados = <List<String>>[];

  /// Erro para a próxima chamada, qualquer que seja.
  Exception? erro;

  void _talvezFalhar() {
    if (erro case final e?) {
      erro = null;
      throw e;
    }
  }

  @override
  Future<bool> temAcesso() async {
    _talvezFalhar();
    return liberado;
  }

  @override
  Future<void> pedirAcesso() async {
    _talvezFalhar();
    pedidos++;
  }

  @override
  Future<List<PastaDeMusica>> pastasDeMusica() async => pastas;

  @override
  Future<void> avisarMudanca(List<String> caminhos) async {
    _talvezFalhar();
    avisados.add(caminhos);
  }

  @override
  Future<void> minimizar() async => minimizado++;
}
