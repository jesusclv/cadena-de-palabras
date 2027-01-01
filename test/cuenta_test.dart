import 'package:cadena_de_palabras/app.dart';
import 'package:cadena_de_palabras/cuenta/autenticacion_firebase.dart';
import 'package:cadena_de_palabras/cuenta/boton_google.dart';
import 'package:cadena_de_palabras/cuenta/sesion.dart';
import 'package:cadena_de_palabras/partida/pantalla_partida.dart';
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:material_ui/material_ui.dart';

import 'apoyo/diccionarios.dart';
import 'apoyo/perfiles.dart';
import 'apoyo/sesiones.dart';

/// RF-01, RF-03 y RF-08: el invitado juega contra el bot, y para jugar en línea
/// hay que iniciar sesión.
void main() {
  group('Sesion', () {
    Future<Sesion> iniciada(AutenticacionFalsa servicio) async {
      final sesion = Sesion(servicio);
      addTearDown(sesion.dispose);
      expect(sesion.estado, isA<SesionPorSaber>());
      await sesion.iniciar();
      await pumpEventQueue();
      return sesion;
    }

    test('sin sesión guardada es un invitado', () async {
      final sesion = await iniciada(AutenticacionFalsa());
      expect(sesion.estado, isA<SinSesion>());
    });

    test('recupera la sesión guardada y sigue sus cambios', () async {
      final servicio = AutenticacionFalsa(guardada: cuentaDePrueba);
      final sesion = await iniciada(servicio);
      expect((sesion.estado as ConSesion).cuenta.id, 'uid');
      servicio.cambiar(null);
      await pumpEventQueue();
      expect(sesion.estado, isA<SinSesion>());
    });

    test('si el servicio no está configurado, no falla la app', () async {
      final sesion = await iniciada(AutenticacionFalsa(disponible: false));
      expect(sesion.estado, isA<SesionNoDisponible>());
    });

    test('entra, cancela, falla y sale', () async {
      final servicio = AutenticacionFalsa()..alEntrar = null;
      final sesion = await iniciada(servicio);
      expect(await sesion.entrarConGoogle(), ResultadoEntrada.cancelo);
      servicio.falla = true;
      expect(await sesion.entrarConGoogle(), ResultadoEntrada.fallo);
      expect(sesion.estado, isA<SinSesion>());

      servicio
        ..falla = false
        ..alEntrar = cuentaDePrueba;
      final entrada = sesion.entrarConGoogle();
      expect(sesion.ocupada, isTrue);
      // Un segundo toque no abre otra ventana ni sale.
      expect(await sesion.entrarConGoogle(), ResultadoEntrada.cancelo);
      expect(await sesion.salir(), isFalse);
      expect(await entrada, ResultadoEntrada.entro);
      expect(sesion.ocupada, isFalse);
      expect(sesion.estado, isA<ConSesion>());

      servicio.falla = true;
      expect(await sesion.salir(), isFalse);
      expect(sesion.estado, isA<ConSesion>());
      servicio.falla = false;
      expect(await sesion.salir(), isTrue);
      expect(sesion.estado, isA<SinSesion>());
    });
  });

  group('después de no cumplir la edad mínima (RF-42)', () {
    final intento = DateTime(2027, 3, 1, 12);
    Future<Sesion> reabrir(MemoriaFalsa memoria) async {
      final sesion = Sesion(AutenticacionFalsa(), memoria: memoria);
      addTearDown(sesion.dispose);
      await sesion.iniciar();
      await pumpEventQueue();
      return sesion;
    }

    for (final (caso, ahora, espera) in [
      ('un minuto después', DateTime(2027, 3, 1, 12, 1), true),
      ('casi un día después', DateTime(2027, 3, 2, 11, 59), true),
      ('un día después', DateTime(2027, 3, 2, 12), false),
      ('con el reloj atrasado unas horas', DateTime(2027, 3, 1, 6), true),
    ]) {
      test('al reabrir $caso, espera: $espera', () async {
        final memoria = MemoriaFalsa()..intento = intento;
        await withClock(Clock.fixed(ahora), () async {
          final sesion = await reabrir(memoria);
          expect(sesion.esperaPorEdad, espera);
          expect(
            await sesion.entrarConGoogle(),
            espera ? ResultadoEntrada.cancelo : ResultadoEntrada.entro,
          );
        });
        // Al vencer no deja nada guardado.
        expect(memoria.intento, espera ? intento : null);
      });
    }

    test('si el teléfono no puede guardar, vale hasta cerrar la app', () async {
      final sesion = await reabrir(MemoriaFalsa()..falla = true);
      expect(sesion.esperaPorEdad, isFalse);
      await sesion.recordarSinEdad();
      expect(sesion.esperaPorEdad, isTrue);
    });
  });

  test('distingue cancelar de un fallo que Android llama «cancelado»', () {
    bool cancelo(GoogleSignInExceptionCode code, String? description) =>
        canceloElJugador(
          GoogleSignInException(code: code, description: description),
        );
    const cancelado = GoogleSignInExceptionCode.canceled;
    // Los dos primeros se vieron en un Galaxy A17 con Android 16; el segundo,
    // sin conexión a internet.
    expect(cancelo(cancelado, '[16] Cancelled by user.'), isTrue);
    expect(cancelo(cancelado, '[16] Account reauth failed.'), isFalse);
    expect(cancelo(cancelado, 'activity is cancelled by the user.'), isTrue);
    expect(cancelo(cancelado, null), isFalse);
    expect(cancelo(GoogleSignInExceptionCode.unknownError, 'cancel'), isFalse);
  });

  Future<Sesion> abrir(
    WidgetTester tester,
    AutenticacionFalsa servicio, {
    PerfilesFalsos? perfiles,
  }) async {
    tester.platformDispatcher.localesTestValue = const [Locale('es', 'MX')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    final sesion = Sesion(servicio);
    addTearDown(sesion.dispose);
    await tester.pumpWidget(
      CadenaDePalabras(
        carga: await cargaLista(),
        sesion: sesion,
        perfiles: perfiles ?? PerfilesFalsos.listos(),
      ),
    );
    await sesion.iniciar();
    await tester.pumpAndSettle();
    return sesion;
  }

  testWidgets('el invitado juega contra Leo sin iniciar sesión', (
    tester,
  ) async {
    await abrir(tester, AutenticacionFalsa());
    expect(find.byType(BotonGoogle), findsNothing);
    await tester.tap(find.text('Jugar contra Leo'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(PantallaPartida), findsOneWidget);
  });

  for (final opcion in ['Retar a un amigo', 'Rival al azar']) {
    testWidgets('«$opcion» pide iniciar sesión', (tester) async {
      final sesion = await abrir(tester, AutenticacionFalsa());
      await tester.tap(find.text(opcion));
      await tester.pumpAndSettle();
      expect(find.text('Inicia sesión para jugar en línea'), findsOneWidget);

      await tester.tap(find.text('Ahora no'));
      await tester.pumpAndSettle();
      expect(find.byType(BotonGoogle), findsNothing);
      expect(find.text('Próximamente'), findsNothing);

      await tester.tap(find.text(opcion));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continuar con Google'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.pumpAndSettle();
      expect(sesion.estado, isA<ConSesion>());
      expect(find.text('Próximamente'), findsOneWidget);
      await tester.tap(find.text('Entendido'));
      await tester.pumpAndSettle();

      // Con la sesión iniciada ya no la pide.
      await tester.tap(find.text(opcion));
      await tester.pumpAndSettle();
      expect(find.text('Próximamente'), findsOneWidget);
    });
  }

  testWidgets('avisa si no se pudo entrar, pero no si se canceló', (
    tester,
  ) async {
    const aviso =
        'No se pudo completar. Revisa tu conexión e inténtalo de nuevo.';
    final servicio = AutenticacionFalsa()..alEntrar = null;
    await abrir(tester, servicio);
    await tester.tap(find.byTooltip('Cuenta'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BotonGoogle));
    await tester.pumpAndSettle();
    expect(find.text(aviso), findsNothing);
    servicio.falla = true;
    await tester.tap(find.byType(BotonGoogle));
    await tester.pumpAndSettle();
    expect(find.text(aviso), findsOneWidget);
    expect(find.byType(BotonGoogle), findsOneWidget);
  });

  testWidgets('muestra la cuenta y permite cerrar sesión', (tester) async {
    final sesion = await abrir(
      tester,
      AutenticacionFalsa(guardada: cuentaDePrueba),
    );
    await tester.tap(find.byTooltip('Cuenta'));
    await tester.pumpAndSettle();
    expect(find.text('lupita@example.com'), findsOneWidget);
    expect(find.text('Lupita22'), findsOneWidget);
    expect(find.bySemanticsLabel('Tortuga'), findsOneWidget);
    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();
    expect(sesion.estado, isA<SinSesion>());
    expect(find.text('Tu cuenta'), findsNothing);
  });

  testWidgets('si no está configurado lo dice y no ofrece entrar', (
    tester,
  ) async {
    await abrir(tester, AutenticacionFalsa(disponible: false));
    await tester.tap(find.text('Rival al azar'));
    await tester.pumpAndSettle();
    expect(
      find.text('El inicio de sesión no está disponible en esta versión.'),
      findsOneWidget,
    );
    expect(find.byType(BotonGoogle), findsNothing);
    await tester.tap(find.text('Cerrar'));
    await tester.pumpAndSettle();
    expect(find.text('Próximamente'), findsNothing);
  });

  testWidgets('accesible, también en pantalla chica con letra al 200 % '
      '(RNF-14)', (tester) async {
    final semantica = tester.ensureSemantics();
    Future<void> comprobar() async {
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    }

    await abrir(tester, AutenticacionFalsa());
    await comprobar();
    await tester.tap(find.byTooltip('Cuenta'));
    await tester.pumpAndSettle();
    await comprobar();

    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    semantica.dispose();
  });
}
