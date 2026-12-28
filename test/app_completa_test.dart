/// La app tal como arranca en el teléfono, con los archivos reales. Va sola en
/// su archivo porque `runApp` necesita que no haya cuadros de otras pruebas.
library;

import 'package:cadena_de_palabras/app.dart';
import 'package:cadena_de_palabras/diccionario/carga_diccionario.dart';
import 'package:cadena_de_palabras/main.dart' as app;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _cargando = 'Preparando el diccionario…';

void main() {
  testWidgets('la app completa carga el diccionario real', (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('es', 'MX')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    app.main();
    await tester.pump();
    // La primera pantalla se ve antes de que termine la carga.
    expect(find.text(_cargando), findsOneWidget);
    await tester.runAsync(() async {
      final carga = tester
          .widget<CadenaDePalabras>(find.byType(CadenaDePalabras))
          .carga;
      while (carga.estado is CargaEnCurso) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(carga.estado, isA<CargaLista>());
    });
    await tester.pumpAndSettle();
    expect(find.text(_cargando), findsNothing);
  });
}
