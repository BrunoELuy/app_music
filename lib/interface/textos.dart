import '../arquivos/leitor_pastas.dart';

String textoFalhaNaLinha(MotivoFalha motivo) => switch (motivo) {
  MotivoFalha.naoExiste => 'Esta pasta não existe mais. Clique em atualizar.',
  MotivoFalha.semPermissao => 'O computador não deixou abrir esta pasta.',
  MotivoFalha.outro => 'Não foi possível abrir. Feche a pasta e tente de novo.',
};

String textoFalhaNaRaiz(MotivoFalha? motivo) => switch (motivo) {
  MotivoFalha.semPermissao =>
    'O computador não deixou abrir esta pasta. Escolha outra pasta.',
  MotivoFalha.naoExiste || MotivoFalha.outro || null =>
    'Se ela está em um pendrive ou HD externo, conecte-o e clique em '
        '"Tentar de novo". Se ela mudou de lugar, escolha a pasta outra vez.',
};

/// 3:07 ou, a partir de uma hora, 1:03:07.
String textoTempo(Duration tempo) {
  String dois(int n) => n.toString().padLeft(2, '0');
  final minutos = tempo.inMinutes.remainder(60);
  final segundos = dois(tempo.inSeconds.remainder(60));
  return tempo.inHours > 0
      ? '${tempo.inHours}:${dois(minutos)}:$segundos'
      : '$minutos:$segundos';
}

String textoAdicionadas(int quantas, {required bool houveFalha}) {
  final inicio = switch (quantas) {
    0 => 'Nenhuma música para adicionar nesta pasta',
    1 => '1 música adicionada à fila',
    _ => '$quantas músicas adicionadas à fila',
  };
  return houveFalha
      ? '$inicio. Uma parte da pasta não pôde ser aberta.'
      : '$inicio.';
}
