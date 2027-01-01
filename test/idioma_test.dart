import 'dart:io';

import 'package:cadena_de_palabras/app.dart';
import 'package:cadena_de_palabras/idioma.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:motor/motor.dart';

import 'apoyo/diccionarios.dart';
import 'apoyo/perfiles.dart';
import 'apoyo/sesiones.dart';

const _enEspanol = 'Puedes jugar palabras en español y en inglés.';
const _enIngles = 'You can play words in Spanish and English.';

void main() {
  group('idioma de la interfaz (RF-28)', () {
    const casos = <(List<Locale>?, Locale)>[
      ([Locale('es')], Locale('es')),
      ([Locale('es', 'MX')], Locale('es', 'MX')),
      ([Locale('es', '419')], Locale('es', '419')),
      ([Locale('en', 'GB')], Locale('en', 'GB')),
      ([Locale('fr', 'FR')], Locale('en')),
      // Solo cuenta el idioma principal del teléfono.
      ([Locale('fr'), Locale('es')], Locale('en')),
      ([Locale('en', 'US'), Locale('es', 'US')], Locale('en', 'US')),
      ([], Locale('en')),
      (null, Locale('en')),
    ];
    for (final (preferidos, esperado) in casos) {
      test('$preferidos → $esperado', () {
        expect(idiomaDeInterfaz(preferidos), esperado);
      });
    }

    Future<void> abrir(WidgetTester tester, List<Locale> idiomas) async {
      tester.platformDispatcher.localesTestValue = idiomas;
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      await tester.pumpWidget(
        CadenaDePalabras(
          carga: await cargaLista(),
          sesion: sesionDePrueba(),
          perfiles: PerfilesFalsos(),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('en español, con la región del teléfono', (tester) async {
      await abrir(tester, const [Locale('es', 'MX')]);
      expect(find.text(_enEspanol), findsOneWidget);
      final contexto = tester.element(find.text(_enEspanol));
      expect(Localizations.localeOf(contexto), const Locale('es', 'MX'));
      // Los textos propios de Material también salen traducidos.
      expect(MaterialLocalizations.of(contexto).cancelButtonLabel, 'Cancelar');
    });

    testWidgets('en inglés con cualquier otro idioma', (tester) async {
      await abrir(tester, const [Locale('fr'), Locale('es')]);
      expect(find.text(_enIngles), findsOneWidget);
      expect(find.text(_enEspanol), findsNothing);
    });

    testWidgets('cambia si cambia el idioma del teléfono', (tester) async {
      await abrir(tester, const [Locale('en', 'US')]);
      expect(find.text(_enIngles), findsOneWidget);
      tester.platformDispatcher.localesTestValue = const [Locale('es', 'US')];
      await tester.pumpAndSettle();
      expect(find.text(_enEspanol), findsOneWidget);
    });

    testWidgets('cabe con la letra al 200 % (RNF-14)', (tester) async {
      tester.view.physicalSize = const Size(320, 480);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await abrir(tester, const [Locale('es', 'MX')]);
      expect(tester.takeException(), isNull);
    });
  });

  test('siempre se aceptan palabras de los dos idiomas (RF-30)', () {
    final diccionario = DiccionarioCompacto(
      File('assets/diccionario/diccionario.bin').readAsBytesSync(),
    );
    for (final palabra in ['español', 'apple', 'Lupita', 'monday']) {
      expect(
        validarPalabra(
          entrada: palabra,
          inicioObjetivo: normalizar(palabra)![0],
          diccionario: diccionario,
          usadas: const {},
        ),
        isA<PalabraValida>(),
        reason: palabra,
      );
    }
  });
}
