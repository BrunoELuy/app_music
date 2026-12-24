import '../arquivos/leitor_pastas.dart';

String textoFalhaNaLinha(MotivoFalha motivo) => switch (motivo) {
  MotivoFalha.naoExiste => 'Esta pasta não existe mais. Clique em atualizar.',
  MotivoFalha.semPermissao => 'O computador não deixou abrir esta pasta.',
  MotivoFalha.outro => 'Não foi possível abrir. Feche a pasta e tente de novo.',
};
