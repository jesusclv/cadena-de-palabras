import 'package:material_ui/material_ui.dart';

import 'diccionario/carga_diccionario.dart';
import 'idioma.dart';
import 'inicio/pantalla_inicio.dart';
import 'l10n/textos.dart';

/// La app: tema, idioma y primera pantalla.
class CadenaDePalabras extends StatelessWidget {
  final CargaDiccionario carga;

  const CadenaDePalabras({super.key, required this.carga});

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
    home: PantallaInicio(carga: carga),
  );
}
