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
