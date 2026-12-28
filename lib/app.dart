import 'package:material_ui/material_ui.dart';

import 'idioma.dart';
import 'inicio/pantalla_inicio.dart';
import 'l10n/textos.dart';

/// La app: tema, idioma y primera pantalla.
class CadenaDePalabras extends StatelessWidget {
  const CadenaDePalabras({super.key});

  static const _color = Colors.teal;

  @override
  Widget build(BuildContext context) => MaterialApp(
    onGenerateTitle: (context) => Textos.of(context).nombreApp,
    localizationsDelegates: Textos.localizationsDelegates,
    supportedLocales: Textos.supportedLocales,
    localeListResolutionCallback: (preferidos, _) =>
        idiomaDeInterfaz(preferidos),
    theme: ThemeData(colorScheme: .fromSeed(seedColor: _color)),
    darkTheme: ThemeData(
      colorScheme: .fromSeed(seedColor: _color, brightness: .dark),
    ),
    home: const PantallaInicio(),
  );
}
