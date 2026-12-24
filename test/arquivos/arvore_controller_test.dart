import 'package:app_music/arquivos/arvore_controller.dart';
import 'package:app_music/arquivos/estado_arvore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../leitor_falso.dart';

void main() {
  late LeitorFalso leitor;

  setUp(() {
    leitor = LeitorFalso({
      '/m': ['Rock/', 'Samba/', 'solta.mp3'],
      '/m/Rock': ['Ao vivo/', '1.mp3'],
      '/m/Rock/Ao vivo': ['show.mp4'],
      '/m/Samba': [],
      '/outra': ['b.mp3'],
    });
  });

  ProviderContainer criar() {
    final c = ProviderContainer.test(
      overrides: [leitorPastasProvider.overrideWithValue(leitor)],
    );
    c.listen(arvoreProvider, (_, _) {});
    return c;
  }

  List<String> linhas(ProviderContainer c) => [
    for (final l in c.read(arvoreProvider).linhas)
      '${'  ' * l.profundidade}${switch (l) {
        LinhaItem(:final item) => '${item.ehPasta ? '+ ' : ''}${item.nome}',
      }}',
  ];

  test('abre a pasta principal sem ler as subpastas', () async {
    final c = criar();
    final arvore = c.read(arvoreProvider.notifier);
    await arvore.abrirRaiz('/m');
    expect(linhas(c), ['+ Rock', '+ Samba', 'solta.mp3']);
    expect(leitor.lidas, ['/m']);
  });
}
