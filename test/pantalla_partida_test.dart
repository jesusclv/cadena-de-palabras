import 'package:cadena_de_palabras/app.dart';
import 'package:cadena_de_palabras/l10n/textos.dart';
import 'package:cadena_de_palabras/partida/pantalla_partida.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:motor/motor.dart';

import 'apoyo/diccionarios.dart';

const _segundo = Duration(seconds: 1);

void main() {
  /// Ana elige la primera letra y Beto responde.
  Future<void> abrir(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('es', 'MX'),
        localizationsDelegates: Textos.localizationsDelegates,
        supportedLocales: Textos.supportedLocales,
        home: PantallaPartida(
          diccionario: diccionarioDePartida(),
          primerTurno: Jugador.b,
          nombres: const {Jugador.a: 'Ana', Jugador.b: 'Beto'},
        ),
      ),
    );
    await tester.pump();
  }

  /// Ana elige [letra] y pasa la transición.
  Future<void> llegarAlTurno(
    WidgetTester tester, [
    String letra = 'C c',
  ]) async {
    await tester.tap(find.widgetWithText(FilledButton, letra));
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
  }

  Future<void> enviar(WidgetTester tester, String palabra) async {
    await tester.enterText(find.byType(TextField), palabra);
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pump();
  }

  TextEditingController campo(WidgetTester tester) =>
      tester.widget<TextField>(find.byType(TextField)).controller!;

  testWidgets('elección, transición y turno (RF-12, RF-15)', (tester) async {
    await abrir(tester);
    expect(find.text('Ana, elige la letra para Beto'), findsOneWidget);
    expect(find.text('8 s'), findsOneWidget);
    for (final letra in ['A a', 'C c', 'E e', 'N n']) {
      expect(find.widgetWithText(FilledButton, letra), findsOneWidget);
    }

    await tester.tap(find.widgetWithText(FilledButton, 'C c'));
    await tester.pump();
    expect(find.text('Pasa el teléfono a Beto'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    // La letra no se ve hasta que arranca el reloj.
    expect(find.text('C c'), findsNothing);

    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Turno de Beto'), findsOneWidget);
    expect(find.text('C c'), findsOneWidget);
    expect(find.text('20 s'), findsOneWidget);
    expect(find.text('Palabras usadas: 0 de 60'), findsOneWidget);
    await tester.pump(_segundo);
    expect(find.text('19 s'), findsOneWidget);

    await enviar(tester, 'cbaa');
    expect(find.text('Pasa el teléfono a Ana'), findsOneWidget);
    expect(find.text('4 puntos'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('A a'), findsOneWidget);
    expect(find.widgetWithText(Chip, 'cbaa'), findsOneWidget);
    expect(find.text('Palabras usadas: 1 de 60'), findsOneWidget);
  });

  testWidgets('dice por qué rechaza cada palabra (JR-04, JR-08)', (
    tester,
  ) async {
    await abrir(tester);
    await llegarAlTurno(tester);
    for (final (palabra, motivo) in [
      ('c4sa', 'Usa solo letras, sin espacios ni signos.'),
      ('ca', 'Debe tener 3 letras o más.'),
      ('abaa', 'Debe empezar con C.'),
      ('cxyz', 'No está en el diccionario.'),
    ]) {
      await enviar(tester, palabra);
      expect(find.text(motivo), findsOneWidget, reason: palabra);
      // Queda seleccionada, para reemplazarla al escribir.
      expect(
        campo(tester).selection,
        TextSelection(baseOffset: 0, extentOffset: palabra.length),
      );
    }

    await enviar(tester, 'cbac');
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    await enviar(tester, 'cbac');
    expect(find.text('Ya se usó en esta partida.'), findsOneWidget);
  });

  group('botón ñ', () {
    final boton = find.widgetWithText(OutlinedButton, 'ñ');

    testWidgets('inserta la ñ en el cursor', (tester) async {
      await abrir(tester);
      await llegarAlTurno(tester);
      await tester.enterText(find.byType(TextField), 'caa');
      campo(tester).selection = const TextSelection.collapsed(offset: 2);
      await tester.pump();

      await tester.tap(boton);
      await tester.pump();
      expect(campo(tester).text, 'caña');
      // El cursor queda después de la ñ y el teclado sigue abierto.
      expect(campo(tester).selection, const TextSelection.collapsed(offset: 3));
      expect(tester.testTextInput.isVisible, isTrue);

      // Y la palabra vale.
      await tester.tap(find.text('Enviar'));
      await tester.pump();
      expect(find.text('Pasa el teléfono a Ana'), findsOneWidget);
    });

    testWidgets('con el campo vacío, la escribe al principio', (tester) async {
      await abrir(tester);
      await llegarAlTurno(tester);
      await tester.tap(boton);
      await tester.pump();
      expect(campo(tester).text, 'ñ');
      expect(campo(tester).selection, const TextSelection.collapsed(offset: 1));
    });

    testWidgets('reemplaza lo seleccionado', (tester) async {
      await abrir(tester);
      await llegarAlTurno(tester);
      await tester.enterText(find.byType(TextField), 'canna');
      campo(tester).selection = const TextSelection(
        baseOffset: 4,
        extentOffset: 2,
      );
      await tester.tap(boton);
      await tester.pump();
      expect(campo(tester).text, 'caña');
      expect(campo(tester).selection, const TextSelection.collapsed(offset: 3));
    });
  });

  testWidgets('el teclado se abre en la transición, pero no escribe', (
    tester,
  ) async {
    await abrir(tester);
    expect(tester.testTextInput.isVisible, isFalse);
    await tester.tap(find.widgetWithText(FilledButton, 'C c'));
    await tester.pump();
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);
    // Nada de lo que se escriba o envíe antes del turno cuenta.
    tester.testTextInput.enterText('cbaa');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pump();
    expect(find.text('Pasa el teléfono a Beto'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    expect(campo(tester).text, isEmpty);
    expect(tester.testTextInput.isVisible, isTrue);
    tester.testTextInput.enterText('cbaa');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pump();
    expect(find.text('Pasa el teléfono a Ana'), findsOneWidget);
  });

  testWidgets('el teclado no corrige ni sugiere', (tester) async {
    await abrir(tester);
    await llegarAlTurno(tester);
    final texto = tester.widget<TextField>(find.byType(TextField));
    expect(texto.autocorrect, isFalse);
    expect(texto.enableSuggestions, isFalse);
  });

  testWidgets('sin responder se pierden las 3 vidas y termina (JR-12)', (
    tester,
  ) async {
    await abrir(tester);
    await llegarAlTurno(tester);
    await tester.pump(const Duration(seconds: 20));
    expect(
      find.text('Se acabó el tiempo. Beto pierde una vida.'),
      findsOneWidget,
    );
    expect(find.text('Beto, elige la letra para Ana'), findsOneWidget);

    // Nadie vuelve a tocar el teléfono: pierden vidas por turnos.
    for (
      var i = 0;
      i < 200 && find.text('Jugar otra vez').evaluate().isEmpty;
      i++
    ) {
      await tester.pump(_segundo);
    }
    expect(find.text('¡Gana Ana!'), findsOneWidget);
    expect(find.text('Beto se quedó sin vidas.'), findsOneWidget);
    expect(find.byTooltip('Rendirse'), findsNothing);
  });

  group('rendirse (RF-10)', () {
    testWidgets('pide confirmación y se puede cancelar', (tester) async {
      await abrir(tester);
      await tester.tap(find.byTooltip('Rendirse'));
      await tester.pump(_segundo);
      expect(find.text('¿Te rindes, Ana?'), findsOneWidget);
      await tester.tap(find.text('Cancelar'));
      await tester.pump(_segundo);
      expect(find.text('Ana, elige la letra para Beto'), findsOneWidget);

      await tester.tap(find.byTooltip('Rendirse'));
      await tester.pump(_segundo);
      await tester.tap(find.widgetWithText(FilledButton, 'Rendirse'));
      await tester.pumpAndSettle();
      expect(find.text('¡Gana Beto!'), findsOneWidget);
      expect(find.text('Ana se rindió.'), findsOneWidget);
    });

    testWidgets('el botón Atrás también pregunta', (tester) async {
      await abrir(tester);
      await tester.binding.handlePopRoute();
      await tester.pump(_segundo);
      expect(find.text('¿Te rindes, Ana?'), findsOneWidget);
    });

    testWidgets('la pregunta no detiene el reloj y se cierra si termina', (
      tester,
    ) async {
      await abrir(tester);
      await tester.tap(find.byTooltip('Rendirse'));
      for (var i = 0; i < 250; i++) {
        await tester.pump(_segundo);
      }
      expect(find.text('¿Te rindes, Ana?'), findsNothing);
      expect(find.text('Jugar otra vez'), findsOneWidget);
    });
  });

  testWidgets('de la pantalla de inicio al resultado y otra vez', (
    tester,
  ) async {
    tester.platformDispatcher.localesTestValue = const [Locale('es', 'MX')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(CadenaDePalabras(carga: await cargaLista()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dos jugadores en este teléfono'));
    await tester.pumpAndSettle();

    // Un nombre escrito y otro predeterminado.
    await tester.enterText(find.byType(TextField).first, '  Ana ');
    await tester.pump();
    final sorteo = find.textContaining('elige la primera letra');
    expect(
      tester.widget<Text>(sorteo).data,
      anyOf(
        startsWith('Ana elige la primera letra y Jugador 2 responde.'),
        startsWith('Jugador 2 elige la primera letra y Ana responde.'),
      ),
    );

    // El diccionario de esta prueba no tiene letras viables: termina enseguida.
    await tester.tap(find.text('Empezar'));
    await tester.pumpAndSettle();
    expect(find.text('Empate'), findsOneWidget);

    await tester.tap(find.text('Jugar otra vez'));
    await tester.pumpAndSettle();
    expect(find.text('Empezar'), findsOneWidget);
    expect(find.text('  Ana '), findsOneWidget);

    await tester.tap(find.text('Empezar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Volver al inicio'));
    await tester.pumpAndSettle();
    expect(find.text('Licencias'), findsOneWidget);
  });

  testWidgets('cabe en una pantalla chica con la letra al 200 % (RNF-14)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await abrir(tester);
    // Sin tocar nada pasan todas las pantallas, hasta el resultado.
    for (var i = 0; i < 250; i++) {
      await tester.pump(_segundo);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('los botones miden 48 dp o más y tienen etiqueta (RNF-14)', (
    tester,
  ) async {
    final semantica = tester.ensureSemantics();
    await abrir(tester);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await llegarAlTurno(tester);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    semantica.dispose();
  });
}
