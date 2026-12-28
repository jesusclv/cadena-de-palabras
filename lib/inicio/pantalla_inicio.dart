import 'package:material_ui/material_ui.dart';

import '../l10n/textos.dart';

/// Primera pantalla. Los modos de juego llegan con RF-12 y RF-14.
class PantallaInicio extends StatelessWidget {
  const PantallaInicio({super.key});

  @override
  Widget build(BuildContext context) {
    final textos = Textos.of(context);
    final estilos = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          // Con letra muy grande el contenido puede no caber (RNF-14).
          child: SingleChildScrollView(
            padding: const .all(24),
            child: Column(
              children: [
                Text(
                  textos.nombreApp,
                  style: estilos.displaySmall,
                  textAlign: .center,
                ),
                const SizedBox(height: 16),
                Text(
                  textos.idiomasDePalabras,
                  style: estilos.bodyLarge,
                  textAlign: .center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
