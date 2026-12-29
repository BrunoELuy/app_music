import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'tela_inicial.dart';

class Aplicativo extends StatelessWidget {
  const Aplicativo({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'App Music',
      debugShowCheckedModeBanner: false,
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: _tema(Brightness.light),
      darkTheme: _tema(Brightness.dark),
      builder: _comBarrasDoSistema,
      home: const TelaInicial(),
    );
  }

  /// No celular, a hora e os botões do sistema ficam sobre a cor da tela.
  Widget _comBarrasDoSistema(BuildContext context, Widget? tela) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    return AnnotatedRegion(
      value: (escuro ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
          .copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: Colors.transparent,
          ),
      child: tela!,
    );
  }

  ThemeData _tema(Brightness brilho) => ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF00695C),
      brightness: brilho,
    ),
    tooltipTheme: const TooltipThemeData(
      waitDuration: Duration(milliseconds: 600),
      textStyle: TextStyle(fontSize: 15, color: Colors.white),
      decoration: BoxDecoration(
        color: Color(0xF0303030),
        borderRadius: BorderRadius.all(Radius.circular(4)),
      ),
    ),
  );
}
