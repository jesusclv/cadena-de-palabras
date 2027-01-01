import 'package:cadena_de_palabras/app.dart';
import 'package:cadena_de_palabras/cuenta/boton_google.dart';
import 'package:cadena_de_palabras/cuenta/sesion.dart';
import 'package:cadena_de_palabras/perfil/avatar.dart';
import 'package:cadena_de_palabras/perfil/pantalla_registro.dart';
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'apoyo/diccionarios.dart';
import 'apoyo/perfiles.dart';
import 'apoyo/sesiones.dart';

/// RF-02 y RF-42: edad, términos, apodo y avatar antes de jugar en línea.
void main() {
  const aceptar = 'Acepto los términos y la política de privacidad';
  const errorDeRed =
      'No se pudo completar. Revisa tu conexión e inténtalo de nuevo.';

  /// Abre la app con la sesión iniciada y toca «Retar a un amigo».
  Future<(Sesion, AutenticacionFalsa)> abrir(
    WidgetTester tester,
    PerfilesFalsos perfiles, {
    Locale idioma = const Locale('es', 'MX'),
    MemoriaFalsa? memoria,
  }) async {
    tester.platformDispatcher.localesTestValue = [idioma];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    final servicio = AutenticacionFalsa(guardada: cuentaDePrueba);
    final sesion = Sesion(servicio, memoria: memoria);
    addTearDown(sesion.dispose);
    await tester.pumpWidget(
      CadenaDePalabras(
        carga: await cargaLista(),
        sesion: sesion,
        perfiles: perfiles,
      ),
    );
    await sesion.iniciar();
    await tester.pumpAndSettle();
    await tester.tap(
      find.text(
        idioma.languageCode == 'es' ? 'Retar a un amigo' : 'Challenge a friend',
      ),
    );
    await tester.pumpAndSettle();
    return (sesion, servicio);
  }

  Future<void> tocar(WidgetTester tester, String texto) async {
    await tester.ensureVisible(find.text(texto));
    await tester.tap(find.text(texto));
    await tester.pumpAndSettle();
  }

  /// Escribe la fecha de nacimiento (dd/mm/aaaa) en el calendario.
  Future<void> nacer(WidgetTester tester, String fecha) async {
    await tocar(tester, 'Elegir fecha');
    await tester.tap(find.byTooltip('Cambiar a modo de entrada'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), fecha);
    await tocar(tester, 'ACEPTAR');
  }

  testWidgets(
    'una cuenta nueva acepta los términos y elige su perfil',
    (tester) => withClock(Clock.fixed(DateTime(2027, 3)), () async {
      final perfiles = PerfilesFalsos();
      await abrir(tester, perfiles);
      expect(find.text('¿Cuándo naciste?'), findsOneWidget);
      // Nada delata la edad mínima.
      expect(find.textContaining('13'), findsNothing);
      await nacer(tester, '01/03/2014');

      await tocar(tester, 'Términos de uso');
      await tocar(tester, 'Política de privacidad');
      expect(perfiles.abiertas, ['terminos', 'privacidad']);
      expect(perfiles.aceptaron, isEmpty);
      await tocar(tester, aceptar);
      expect(perfiles.aceptaron, {'uid'});

      await tester.enterText(find.byType(TextField), 'Lupita22');
      await tester.ensureVisible(find.bySemanticsLabel('Pulpo'));
      await tester.tap(find.bySemanticsLabel('Pulpo'));
      await tocar(tester, 'Continuar');
      // Avisa que no se puede cambiar, y permite arrepentirse.
      expect(find.text('¿Te llamarás «Lupita22»?'), findsOneWidget);
      expect(
        find.text('Después no podrás cambiar tu apodo ni tu avatar.'),
        findsOneWidget,
      );
      await tocar(tester, 'Cambiar');
      expect(perfiles.perfiles, isEmpty);
      await tocar(tester, 'Continuar');
      await tocar(tester, 'Guardar');
      expect(perfiles.perfiles['uid']!.apodo, 'Lupita22');
      expect(perfiles.perfiles['uid']!.avatar, Avatar.pulpo);
      expect(find.text('Próximamente'), findsOneWidget);
    }),
  );

  testWidgets(
    'sin la edad mínima no hay cuenta ni otro intento, pero sí Leo',
    (tester) => withClock(Clock.fixed(DateTime(2027, 3)), () async {
      final perfiles = PerfilesFalsos();
      final memoria = MemoriaFalsa();
      final (sesion, servicio) = await abrir(
        tester,
        perfiles,
        memoria: memoria,
      );
      servicio.falla = true;
      await nacer(tester, '02/03/2014');
      // No dice que borró la cuenta si no pudo, ni deja elegir otra fecha.
      expect(find.text(errorDeRed), findsOneWidget);
      expect(find.text('Elegir fecha'), findsNothing);
      expect(sesion.estado, isA<ConSesion>());
      await tester.tap(find.byTooltip('Atrás'));
      await tester.pumpAndSettle();
      await tocar(tester, 'Rival al azar');
      expect(find.text(errorDeRed), findsOneWidget);

      servicio.falla = false;
      await tocar(tester, 'Reintentar');
      expect(find.text('No puedes crear una cuenta'), findsOneWidget);
      expect(servicio.borradas, 1);
      expect(sesion.estado, isA<SinSesion>());
      expect(memoria.intento, DateTime(2027, 3));
      await tocar(tester, 'Volver al inicio');
      expect(find.text('Próximamente'), findsNothing);
      expect(find.text('Jugar contra Leo'), findsOneWidget);
      expect(perfiles.aceptaron, isEmpty);

      // No ofrece entrar otra vez.
      await tocar(tester, 'Retar a un amigo');
      expect(
        find.text(
          'Ahora no se puede iniciar sesión en este teléfono. '
          'Puedes seguir jugando contra Leo.',
        ),
        findsOneWidget,
      );
      expect(find.byType(BotonGoogle), findsNothing);
    }),
  );

  testWidgets('si los términos cambian, solo pide aceptarlos', (tester) async {
    final perfiles = PerfilesFalsos(perfiles: {'uid': perfilDePrueba});
    await abrir(tester, perfiles);
    expect(find.text('¿Cuándo naciste?'), findsNothing);
    await tocar(tester, aceptar);
    expect(find.text('Próximamente'), findsOneWidget);
    expect(perfiles.aceptaron, {'uid'});
  });

  testWidgets('sigue donde se quedó y no pregunta nada si ya terminó', (
    tester,
  ) async {
    await abrir(tester, PerfilesFalsos(aceptaron: ['uid']));
    expect(find.text('Elige tu apodo y tu avatar'), findsOneWidget);
    await tester.tap(find.byTooltip('Atrás'));
    await tester.pumpAndSettle();
    expect(find.text('Próximamente'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await abrir(tester, PerfilesFalsos.listos());
    expect(find.byType(PantallaRegistro), findsNothing);
    expect(find.text('Próximamente'), findsOneWidget);
  });

  testWidgets('explica por qué no acepta un apodo', (tester) async {
    final perfiles = PerfilesFalsos(
      aceptaron: ['uid'],
      perfiles: {'otro': perfilDePrueba},
    );
    await abrir(tester, perfiles);
    for (final (apodo, motivo) in [
      ('yo', 'Debe tener 3 caracteres o más.'),
      ('ana luz', 'Usa solo letras sin acento, números y guion bajo.'),
      ('cagon', 'Ese apodo no está permitido. Elige otro.'),
      ('LUPITA22', 'Ese apodo ya está en uso. Elige otro.'),
    ]) {
      await tester.enterText(find.byType(TextField), apodo);
      await tocar(tester, 'Continuar');
      expect(find.text(motivo), findsOneWidget, reason: apodo);
    }
    // Alguien lo toma mientras se confirma.
    perfiles.seAdelantan = true;
    await tester.enterText(find.byType(TextField), 'Rayo');
    await tocar(tester, 'Continuar');
    await tocar(tester, 'Guardar');
    expect(find.text('Ese apodo ya está en uso. Elige otro.'), findsOneWidget);
    expect(perfiles.perfiles.keys, ['otro']);
  });

  testWidgets('sin conexión avisa y permite reintentar', (tester) async {
    final perfiles = PerfilesFalsos(aceptaron: ['uid'])..falla = true;
    await abrir(tester, perfiles);
    expect(find.text(errorDeRed), findsOneWidget);
    perfiles.falla = false;
    await tocar(tester, 'Reintentar');
    await tester.enterText(find.byType(TextField), 'Rayo');
    perfiles.falla = true;
    await tocar(tester, 'Continuar');
    expect(find.text(errorDeRed), findsOneWidget);
    expect(perfiles.perfiles, isEmpty);
  });

  testWidgets('en inglés abre las páginas en inglés y avisa si no puede', (
    tester,
  ) async {
    final perfiles = PerfilesFalsos(perfiles: {'uid': perfilDePrueba});
    await abrir(tester, perfiles, idioma: const Locale('en', 'US'));
    perfiles.falla = true;
    await tocar(tester, 'Terms of use');
    expect(perfiles.abiertas, ['en/terms']);
    expect(find.text("Couldn't open the page."), findsOneWidget);
  });

  testWidgets('accesible, también en pantalla chica con letra al 200 % '
      '(RNF-14)', (tester) async {
    final semantica = tester.ensureSemantics();
    Future<void> comprobar() async {
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    }

    for (final (perfiles, titulo) in [
      (PerfilesFalsos(), '¿Cuándo naciste?'),
      (
        PerfilesFalsos(perfiles: {'uid': perfilDePrueba}),
        'Antes de jugar en línea',
      ),
      (PerfilesFalsos(aceptaron: ['uid']), 'Elige tu apodo y tu avatar'),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await abrir(tester, perfiles);
      expect(find.text(titulo), findsOneWidget);
      await comprobar();
      tester.view.physicalSize = const Size(320, 480);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      tester.view.reset();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    }
    semantica.dispose();
  });
}
