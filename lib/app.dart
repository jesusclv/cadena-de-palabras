import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart';

import 'cuenta/sesion.dart';
import 'diccionario/carga_diccionario.dart';
import 'idioma.dart';
import 'inicio/pantalla_inicio.dart';
import 'l10n/textos.dart';

/// La app: tema, idioma y primera pantalla.
class CadenaDePalabras extends StatelessWidget {
  final CargaDiccionario carga;
  final Sesion sesion;

  const CadenaDePalabras({
    super.key,
    required this.carga,
    required this.sesion,
  });

  static const _color = Colors.teal;

  static ThemeData _tema(Brightness brillo) => ThemeData(
    colorScheme: .fromSeed(seedColor: _color, brightness: brillo),
    // La flecha para volver la pone Flutter; así también es de Hugeicons.
    actionIconTheme: ActionIconThemeData(
      backButtonIconBuilder: (_) => const HugeIcon(
        icon: HugeIcons.strokeRoundedArrowLeft01,
        matchTextDirection: true,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => MaterialApp(
    onGenerateTitle: (context) => Textos.of(context).nombreApp,
    localizationsDelegates: Textos.localizationsDelegates,
    supportedLocales: Textos.supportedLocales,
    localeListResolutionCallback: (preferidos, _) =>
        idiomaDeInterfaz(preferidos),
    theme: _tema(.light),
    darkTheme: _tema(.dark),
    home: PantallaInicio(carga: carga, sesion: sesion),
  );
}
