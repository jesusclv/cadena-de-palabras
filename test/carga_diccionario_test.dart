import 'dart:async';

import 'package:cadena_de_palabras/app.dart';
import 'package:cadena_de_palabras/diccionario/carga_diccionario.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'apoyo/diccionarios.dart';
import 'apoyo/perfiles.dart';
import 'apoyo/sesiones.dart';

const _cargando = 'Preparando el diccionario…';
const _error = 'No se pudo abrir el diccionario.';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('lee los archivos reales en menos de 2 s (RNF-02)', () async {
    // En la computadora. En un teléfono se mide aparte, para H0.
    final reloj = Stopwatch()..start();
    final diccionarios = await leerDiccionarios(rootBundle);
    expect(reloj.elapsed, lessThan(const Duration(seconds: 2)));
    expect(diccionarios.completo.contiene('casa'), isTrue);
    expect(diccionarios.completo.contiene('apple'), isTrue);
    expect(diccionarios.comunes.cantidad, greaterThan(0));
  });

  test('rechaza dos archivos de versiones distintas (RF-38)', () {
    expect(
      () => diccionariosDePrueba(version: 2, versionComunes: 1),
      throwsFormatException,
    );
  });

  test('no carga dos veces', () async {
    var lecturas = 0;
    final carga = CargaDiccionario(() async {
      lecturas++;
      return diccionariosDePrueba();
    });
    await Future.wait([carga.iniciar(), carga.iniciar()]);
    await carga.iniciar();
    expect(lecturas, 1);
    expect(carga.estado, isA<CargaLista>());
  });

  group('pantalla de inicio (RF-25)', () {
    Future<void> abrir(WidgetTester tester, CargaDiccionario carga) async {
      tester.platformDispatcher.localesTestValue = const [Locale('es', 'MX')];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      await tester.pumpWidget(
        CadenaDePalabras(
          carga: carga,
          sesion: sesionDePrueba(),
          perfiles: PerfilesFalsos(),
        ),
      );
      await tester.pump();
    }

    testWidgets('avisa mientras carga y sigue respondiendo', (tester) async {
      final lectura = Completer<Diccionarios>();
      final carga = CargaDiccionario(() => lectura.future);
      unawaited(carga.iniciar());
      await abrir(tester, carga);
      expect(find.text(_cargando), findsOneWidget);

      // Se puede entrar a otra pantalla y volver sin esperar.
      await tester.tap(find.text('Licencias'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(LicensePage), findsOneWidget);
      Navigator.of(tester.element(find.byType(LicensePage))).pop();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      lectura.complete(diccionariosDePrueba());
      await tester.pumpAndSettle();
      expect(find.text(_cargando), findsNothing);
    });

    testWidgets('si falla, avisa y permite reintentar', (tester) async {
      var falla = true;
      final carga = CargaDiccionario(() async {
        if (falla) throw const FormatException('dañado');
        return diccionariosDePrueba();
      });
      await carga.iniciar();
      expect(tester.takeException(), isFormatException);
      await abrir(tester, carga);
      expect(find.text(_error), findsOneWidget);

      falla = false;
      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();
      expect(find.text(_error), findsNothing);
      expect(carga.estado, isA<CargaLista>());
    });
  });
}
