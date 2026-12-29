import 'package:path/path.dart' as p;

import '../arquivos/estado_arvore.dart';
import '../arquivos/leitor_pastas.dart';
import '../arquivos/nomes.dart';
import '../arquivos/organizador.dart';

String textoFalhaNaLinha(MotivoFalha motivo) => switch (motivo) {
  MotivoFalha.naoExiste =>
    'Esta pasta não existe mais. Aperte o botão de atualizar.',
  MotivoFalha.semPermissao => 'O sistema não deixou abrir esta pasta.',
  MotivoFalha.outro => 'Não foi possível abrir. Feche a pasta e tente de novo.',
};

String textoFalhaNaRaiz(MotivoFalha? motivo) => switch (motivo) {
  MotivoFalha.semPermissao =>
    'O sistema não deixou abrir esta pasta. Escolha outra pasta.',
  MotivoFalha.naoExiste || MotivoFalha.outro || null =>
    'Se ela está em um pendrive ou HD externo, conecte-o e aperte '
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

String textoAchadas(int quantas, String termo, {required bool houveFalha}) {
  final inicio = switch (quantas) {
    0 => 'Nenhuma música com "$termo" no nome',
    1 => '1 música encontrada',
    _ => '$quantas músicas encontradas',
  };
  return houveFalha
      ? '$inicio. Uma parte das pastas não pôde ser aberta.'
      : inicio;
}

/// A pasta onde [caminho] está, a partir da principal: "Rock › Ao vivo". Com
/// mais de uma principal, começa pelo nome dela.
String textoPasta(String caminho, List<PastaPrincipal> raizes) {
  final pasta = p.dirname(caminho);
  for (final raiz in raizes) {
    if (p.equals(raiz.caminho, pasta)) return raiz.nome;
    if (p.isWithin(raiz.caminho, pasta)) {
      return [
        if (raizes.length > 1) raiz.nome,
        ...p.split(p.relative(pasta, from: raiz.caminho)),
      ].join(' › ');
    }
  }
  return p.basename(pasta);
}

String textoProblemaNome(ProblemaNome problema) => switch (problema) {
  ProblemaNome.vazio => 'Escreva um nome.',
  ProblemaNome.caractere =>
    r'O nome não pode ter nenhum destes sinais: \ / : * ? " < > |',
  ProblemaNome.pontoOuEspacoNoFim =>
    'O nome não pode terminar com ponto nem com espaço.',
  ProblemaNome.comecaComPonto => 'O nome não pode começar com ponto.',
  ProblemaNome.reservado =>
    'O Windows não aceita esse nome. Escreva outro, ou acrescente uma palavra.',
  ProblemaNome.longo => 'O nome é comprido demais. Escreva um mais curto.',
};

/// Explica o que houve depois que [de] passou a ser [para].
String textoMudou(String de, String para, {required bool sobrou}) {
  final antes = p.basename(de);
  final depois = p.basename(para);
  final pasta = p.basename(p.dirname(para));
  if (sobrou) {
    return '"$antes" foi copiado para "$pasta", mas uma parte ficou também no '
        'lugar antigo, porque está em uso. Nada se perdeu.';
  }
  if (p.equals(p.dirname(de), p.dirname(para))) {
    return '"$antes" agora se chama "$depois".';
  }
  return antes == depois
      ? '"$antes" agora está em "$pasta".'
      : '"$antes" agora está em "$pasta" e se chama "$depois".';
}

String textoNaoMudou(String nome, MotivoMudanca motivo) => switch (motivo) {
  MotivoMudanca.naoExiste =>
    '"$nome" não está mais nesse lugar. Aperte o botão de atualizar.',
  MotivoMudanca.destinoSumiu =>
    'A pasta de destino não existe mais. Aperte o botão de atualizar.',
  MotivoMudanca.semPermissao =>
    'O sistema não deixou mudar "$nome". Feche outros programas que possam '
        'estar usando e tente de novo.',
  MotivoMudanca.emUso =>
    '"$nome" está aberto em outro programa. Feche-o e tente de novo.',
  MotivoMudanca.semEspaco =>
    'Não há espaço no destino. "$nome" continua onde estava.',
  MotivoMudanca.dentroDeSi => 'Uma pasta não pode ir para dentro dela mesma.',
  MotivoMudanca.ocupado =>
    'Outra mudança ainda está terminando. Espere e tente de novo.',
  MotivoMudanca.outro =>
    'Não foi possível mudar "$nome". Ele continua onde estava.',
};

String textoDesfazer(String nome, ResultadoMudanca volta) => switch (volta) {
  Mudou() => 'Desfeito: "$nome" voltou ao que era.',
  Conflito() =>
    'Não foi possível desfazer: já existe outro "$nome" no lugar antigo.',
  NaoMudou(:final motivo) => textoNaoMudou(nome, motivo),
};
