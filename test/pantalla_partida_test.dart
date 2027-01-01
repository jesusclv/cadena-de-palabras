import 'package:cadena_de_palabras/app.dart';
import 'package:cadena_de_palabras/l10n/textos.dart';
import 'package:cadena_de_palabras/partida/controlador_partida.dart';
import 'package:cadena_de_palabras/partida/marcador.dart';
import 'package:cadena_de_palabras/partida/pantalla_partida.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:motor/motor.dart';

import 'apoyo/diccionarios.dart';
import 'apoyo/perfiles.dart';
import 'apoyo/sesiones.dart';

const _segundo = Duration(seconds: 1);

void main() {
  Future<void> abrir(
    WidgetTester tester, {
    Jugador primerTurno = jugadorBot,
    double fallo = 0,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('es', 'MX'),
        localizationsDelegates: Textos.localizationsDelegates,
        supportedLocales: Textos.supportedLocales,
        home: PantallaPartida(
          diccionario: diccionarioDePartida(),
          bot: botDePrueba(fallo: fallo),
          primerTurno: primerTurno,
        ),
      ),
    );
    await tester.pump();
  }

  bool visible(Finder buscado) => buscado.evaluate().isNotEmpty;

  /// Avanza hasta que aparezca [buscado].
  Future<void> esperar(WidgetTester tester, Finder buscado) async {
    await tester.pump(); // Que se vea lo que se acaba de tocar.
    for (var i = 0; i < 300 && !visible(buscado); i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(buscado, findsOneWidget);
  }

  /// La persona elige la C, el bot juega y le toca responder a la persona.
  /// Devuelve la letra que le tocó.
  Future<String> llegarAMiTurno(WidgetTester tester) async {
    await abrir(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'C c'));
    await esperar(tester, find.text('Tu turno'));
    final etiqueta = tester
        .widget<TextField>(find.byType(TextField))
        .decoration!
        .labelText!;
    return etiqueta[etiqueta.length - 1].toLowerCase();
  }

  Future<void> enviar(WidgetTester tester, String palabra) async {
    await tester.enterText(find.byType(TextField), palabra);
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pump();
  }

  TextEditingController campo(WidgetTester tester) =>
      tester.widget<TextField>(find.byType(TextField)).controller!;

  testWidgets('elección, turno del bot y turno de la persona (RF-15)', (
    tester,
  ) async {
    await abrir(tester);
    // Leo siempre aparece como jugador automático (JR-16).
    expect(find.bySemanticsLabel(RegExp('Jugador automático')), findsOneWidget);
    expect(find.byType(Icon), findsNothing, reason: 'todos de Hugeicons');
    expect(find.text('Leo'), findsOneWidget);
    expect(find.text('Elige la letra para Leo'), findsOneWidget);
    expect(find.text('8 s'), findsOneWidget);
    for (final letra in ['A a', 'C c', 'E e', 'N n']) {
      expect(find.widgetWithText(FilledButton, letra), findsOneWidget);
    }

    await tester.tap(find.widgetWithText(FilledButton, 'C c'));
    await tester.pump();
    expect(find.text('Turno de Leo'), findsOneWidget);
    expect(find.text('Leo está pensando…'), findsOneWidget);
    expect(find.text('C c'), findsOneWidget);
    expect(find.text('15 s'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);

    await esperar(tester, find.text('Tu turno'));
    expect(find.textContaining('Leo jugó «c'), findsOneWidget);
    expect(find.byType(Chip), findsOneWidget);
    expect(find.text('Palabras usadas: 1'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('si el bot elige la letra, sus botones no se tocan', (
    tester,
  ) async {
    await abrir(tester, primerTurno: persona);
    expect(find.text('Leo está eligiendo tu letra…'), findsOneWidget);
    final boton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'C c'),
    );
    expect(boton.onPressed, isNull);
    await esperar(tester, find.text('Tu turno'));
    expect(find.textContaining('Leo jugó'), findsNothing);
  });

  testWidgets('dice por qué rechaza cada palabra (JR-04, JR-08)', (
    tester,
  ) async {
    final letra = await llegarAMiTurno(tester);
    final otra = letra == 'a' ? 'c' : 'a';
    final usada = tester
        .widget<Text>(
          find.descendant(of: find.byType(Chip), matching: find.byType(Text)),
        )
        .data!;
    for (final (palabra, motivo) in [
      ('${letra}4sa', 'Usa solo letras, sin espacios ni signos.'),
      ('   ', 'Escribe una palabra.'),
      ('${otra}baa', 'Debe empezar con ${letra.toUpperCase()}.'),
      ('${letra}xyz', 'No está en el diccionario.'),
      if (usada.startsWith(letra)) (usada, 'Ya se usó en esta partida.'),
    ]) {
      await enviar(tester, palabra);
      expect(find.text(motivo), findsOneWidget, reason: palabra);
      // Queda seleccionada, para reemplazarla al escribir.
      expect(
        campo(tester).selection,
        TextSelection(baseOffset: 0, extentOffset: palabra.length),
      );
    }
  });

  testWidgets('rechaza una palabra repetida (JR-04 e)', (tester) async {
    await llegarAMiTurno(tester);
    // El bot responde a la misma letra: se repite la palabra anterior.
    for (var i = 0; i < 20; i++) {
      final etiqueta = tester
          .widget<TextField>(find.byType(TextField))
          .decoration!
          .labelText!;
      final letra = etiqueta[etiqueta.length - 1].toLowerCase();
      final usadas = [
        for (final chip in tester.widgetList<Chip>(find.byType(Chip)))
          (chip.label as Text).data!,
      ];
      final repetida = usadas.where((p) => p.startsWith(letra)).firstOrNull;
      if (repetida != null) {
        await enviar(tester, repetida);
        expect(find.text('Ya se usó en esta partida.'), findsOneWidget);
        return;
      }
      final libre = [
        for (final media in 'bdfghjklm'.split('')) '$letra${media}a$letra',
      ].firstWhere((p) => !usadas.contains(p));
      await enviar(tester, libre);
      await esperar(tester, find.text('Tu turno'));
    }
    fail('Ninguna letra se repitió.');
  });

  group('botón ñ', () {
    final boton = find.widgetWithText(OutlinedButton, 'ñ');

    testWidgets('inserta la ñ en el cursor', (tester) async {
      await llegarAMiTurno(tester);
      await tester.enterText(find.byType(TextField), 'caa');
      campo(tester).selection = const TextSelection.collapsed(offset: 2);
      await tester.pump();

      await tester.tap(boton);
      await tester.pump();
      expect(campo(tester).text, 'caña');
      // El cursor queda después de la ñ y el teclado sigue abierto.
      expect(campo(tester).selection, const TextSelection.collapsed(offset: 3));
      expect(tester.testTextInput.isVisible, isTrue);
    });

    testWidgets('con el campo vacío, la escribe al principio', (tester) async {
      await llegarAMiTurno(tester);
      await tester.tap(boton);
      await tester.pump();
      expect(campo(tester).text, 'ñ');
      expect(campo(tester).selection, const TextSelection.collapsed(offset: 1));
    });

    testWidgets('reemplaza lo seleccionado', (tester) async {
      await llegarAMiTurno(tester);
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

  testWidgets('el teclado sigue abierto en el turno del bot, sin escribir', (
    tester,
  ) async {
    final letra = await llegarAMiTurno(tester);
    expect(tester.testTextInput.isVisible, isTrue);
    await enviar(tester, '${letra}maa');
    expect(find.text('Turno de Leo'), findsOneWidget);
    expect(tester.testTextInput.isVisible, isTrue);

    // Lo que se escriba o envíe en el turno del bot no cuenta.
    tester.testTextInput.enterText('caña');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pump();
    expect(find.text('Turno de Leo'), findsOneWidget);
    await esperar(tester, find.text('Tu turno'));
    expect(campo(tester).text, isEmpty);
    expect(tester.testTextInput.isVisible, isTrue);
  });

  testWidgets('el teclado no corrige ni sugiere', (tester) async {
    await llegarAMiTurno(tester);
    final texto = tester.widget<TextField>(find.byType(TextField));
    expect(texto.autocorrect, isFalse);
    expect(texto.enableSuggestions, isFalse);
  });

  testWidgets('sin responder se pierden las 3 vidas (JR-11, JR-12)', (
    tester,
  ) async {
    await abrir(tester, primerTurno: persona);
    await esperar(tester, find.text('Se acabó el tiempo. Pierdes una vida.'));
    expect(find.text('Elige la letra para Leo'), findsOneWidget);
    for (var i = 0; i < 200 && !visible(find.text('Ganó Leo')); i++) {
      await tester.pump(_segundo);
    }
    expect(find.text('Ganó Leo'), findsOneWidget);
    expect(find.text('Te quedaste sin vidas.'), findsOneWidget);
    expect(find.byTooltip('Rendirse'), findsNothing);
  });

  testWidgets('si el bot se queda sin tiempo pierde sus vidas (JR-16)', (
    tester,
  ) async {
    await abrir(tester, fallo: 1);
    await tester.tap(find.widgetWithText(FilledButton, 'C c'));
    for (var vida = 0; vida < 2; vida++) {
      await esperar(
        tester,
        find.text('A Leo se le acabó el tiempo y pierde una vida.'),
      );
      await esperar(tester, find.text('Tu turno'));
      final etiqueta = tester
          .widget<TextField>(find.byType(TextField))
          .decoration!
          .labelText!;
      final letra = etiqueta[etiqueta.length - 1].toLowerCase();
      await enviar(tester, '$letra${vida == 0 ? 'b' : 'd'}aa');
    }
    await esperar(tester, find.text('¡Ganaste!'));
    expect(find.text('Leo se quedó sin vidas.'), findsOneWidget);
  });

  group('rendirse (RF-10)', () {
    testWidgets('pide confirmación y se puede cancelar', (tester) async {
      await abrir(tester);
      await tester.tap(find.byTooltip('Rendirse'));
      await tester.pump(_segundo);
      expect(find.text('¿Te rindes?'), findsOneWidget);
      await tester.tap(find.text('Cancelar'));
      await tester.pump(_segundo);
      expect(find.text('Elige la letra para Leo'), findsOneWidget);

      await tester.tap(find.byTooltip('Rendirse'));
      await tester.pump(_segundo);
      await tester.tap(find.widgetWithText(FilledButton, 'Rendirse'));
      await tester.pumpAndSettle();
      expect(find.text('Ganó Leo'), findsOneWidget);
      expect(find.text('Te rendiste.'), findsOneWidget);
    });

    testWidgets('el botón Atrás también pregunta', (tester) async {
      await abrir(tester);
      await tester.binding.handlePopRoute();
      await tester.pump(_segundo);
      expect(find.text('¿Te rindes?'), findsOneWidget);
    });

    testWidgets('la pregunta no detiene el reloj y se cierra si termina', (
      tester,
    ) async {
      await abrir(tester);
      await tester.tap(find.byTooltip('Rendirse'));
      for (var i = 0; i < 250; i++) {
        await tester.pump(_segundo);
      }
      expect(find.text('¿Te rindes?'), findsNothing);
      expect(find.text('Jugar otra vez'), findsOneWidget);
    });
  });

  testWidgets('cada turno empieza con la letra y el reloj a la vista (RF-15)', (
    tester,
  ) async {
    // Un teléfono de gama media con el teclado abierto.
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.8125;
    tester.view.viewInsets = const FakeViewPadding(bottom: 1000);
    addTearDown(tester.view.reset);
    ScrollPosition lista() => tester
        .state<ScrollableState>(
          find.descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable).first,
          ),
        )
        .position;

    // Mientras el bot elige la letra, el campo está oculto y no debe mover la
    // lista aunque no quepa.
    await abrir(tester, primerTurno: persona);
    expect(lista().maxScrollExtent, greaterThan(0));
    for (var i = 0; i < 300 && !visible(find.byType(TextField)); i++) {
      expect(lista().pixels, 0);
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Tu turno'), findsOneWidget);

    // Si la persona la movió, el turno siguiente vuelve arriba.
    final etiqueta = tester
        .widget<TextField>(find.byType(TextField))
        .decoration!
        .labelText!;
    lista().jumpTo(lista().maxScrollExtent);
    await enviar(tester, '${etiqueta[etiqueta.length - 1].toLowerCase()}maa');
    expect(find.text('Turno de Leo'), findsOneWidget);
    expect(lista().pixels, 0);
  });

  group('pausa al dejar la app (RF-14)', () {
    Future<void> salir(WidgetTester tester) async {
      for (final estado in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(estado);
      }
      await tester.pump(const Duration(hours: 1));
    }

    Future<void> volver(WidgetTester tester) async {
      for (final estado in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(estado);
      }
      await tester.pump(_segundo);
    }

    testWidgets('espera a «Continuar» y conserva el tiempo y lo escrito', (
      tester,
    ) async {
      final letra = await llegarAMiTurno(tester);
      final escrito = '${letra}ma';
      await tester.enterText(find.byType(TextField), escrito);
      await tester.pump(const Duration(seconds: 3));
      final segundos = find.textContaining(RegExp(r'^\d+ s$'));
      final antes = tester.widget<Text>(segundos).data;

      await salir(tester);
      await volver(tester);
      expect(find.text('Partida en pausa'), findsOneWidget);
      // No se ve la letra ni las palabras, ni hay teclado.
      expect(segundos, findsNothing);
      expect(find.byType(LetraGrande), findsNothing);
      expect(find.byType(Chip), findsNothing);
      expect(find.byType(TextField), findsNothing);
      expect(tester.testTextInput.isVisible, isFalse);
      await tester.pump(const Duration(minutes: 1));

      await tester.tap(find.text('Continuar'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Tu turno'), findsOneWidget);
      expect(tester.widget<Text>(segundos).data, antes);
      expect(campo(tester).text, escrito);
      expect(tester.testTextInput.isVisible, isTrue);
      await enviar(tester, '${escrito}a');
      expect(find.text('Turno de Leo'), findsOneWidget);
    });

    testWidgets('al elegir letra también, y sin abrir el teclado', (
      tester,
    ) async {
      await abrir(tester);
      await salir(tester);
      await volver(tester);
      expect(find.widgetWithText(FilledButton, 'C c'), findsNothing);
      expect(tester.testTextInput.isVisible, isFalse);
      await tester.tap(find.text('Continuar'));
      await tester.pump();
      expect(find.text('8 s'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'C c'), findsOneWidget);
    });

    testWidgets('cierra la pregunta de rendirse, y en pausa se puede rendir', (
      tester,
    ) async {
      await abrir(tester);
      await tester.tap(find.byTooltip('Rendirse'));
      await tester.pump(_segundo);
      await salir(tester);
      await volver(tester);
      expect(find.text('¿Te rindes?'), findsNothing);
      expect(find.text('Continuar'), findsOneWidget);

      await tester.tap(find.byTooltip('Rendirse'));
      await tester.pump(_segundo);
      expect(find.text('Leo gana la partida.'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Rendirse'));
      await tester.pumpAndSettle();
      expect(find.text('Te rendiste.'), findsOneWidget);
    });
  });

  group('etapas (JR-06, JR-09)', () {
    /// Desde la palabra 2 se piden 2 letras.
    Future<void> abrirConDosLetras(WidgetTester tester) async {
      final diccionario = DiccionarioCompacto(
        codificarDiccionario(palabrasDeVariasLetras, version: 1),
      );
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('es', 'MX'),
          localizationsDelegates: Textos.localizationsDelegates,
          supportedLocales: Textos.supportedLocales,
          home: PantallaPartida(
            diccionario: diccionario,
            bot: Bot(
              comunes: ListaComun(
                codificarListaComun({
                  for (final p in palabrasDeVariasLetras) p: 1,
                }, version: 1),
              ),
              diccionario: diccionario,
              configuracion: const ConfiguracionBot(
                etapas: [EtapaBot(fallo: 0, rango: 1, candidatas: 1)],
              ),
            ),
            primerTurno: jugadorBot,
            configuracion: const ConfiguracionPartida(
              minimoConVariasLetras: 1,
              etapas: [
                Etapa(desde: 1, letras: 1, tiempo: Duration(seconds: 15)),
                Etapa(desde: 2, letras: 2, tiempo: Duration(seconds: 15)),
                Etapa(desde: 3, letras: 2, tiempo: Duration(seconds: 12)),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'C c'));
      await esperar(tester, find.text('Tu turno'));
    }

    testWidgets('avisa, resalta las letras que hay que usar y las exige', (
      tester,
    ) async {
      await abrirConDosLetras(tester);
      expect(find.text('¡Ahora con 2 letras!'), findsOneWidget);
      final palabra = tester
          .widget<PalabraAnterior>(find.byType(PalabraAnterior))
          .palabra;
      final inicio = palabra.substring(2);
      expect(
        find.descendant(
          of: find.byType(LetraGrande),
          matching: find.text(inicio.toUpperCase()),
        ),
        findsOneWidget,
      );
      expect(find.text('Palabra con ${inicio.toUpperCase()}'), findsOneWidget);

      // Resalta esas letras y ninguna más.
      final texto = tester.widget<Text>(find.text('Leo jugó «$palabra».'));
      final resaltados = [
        for (final parte in (texto.textSpan! as TextSpan).children!)
          if (parte.style?.backgroundColor != null) (parte as TextSpan).text,
      ];
      expect(resaltados, [inicio]);

      final otra = inicio[1] == 'a' ? 'c' : 'a';
      await enviar(tester, '${inicio[0]}${otra}aa');
      expect(
        find.text('Debe empezar con ${inicio.toUpperCase()}.'),
        findsOneWidget,
      );

      // El aviso se quita solo.
      await tester.pump(const Duration(seconds: 3));
      await tester.pump(_segundo);
      expect(find.text('¡Ahora con 2 letras!'), findsNothing);
    });

    testWidgets('si solo baja el tiempo, avisa los segundos', (tester) async {
      await abrirConDosLetras(tester);
      final palabra = tester
          .widget<PalabraAnterior>(find.byType(PalabraAnterior))
          .palabra;
      final inicio = palabra.substring(2);
      final jugada = palabrasDeVariasLetras.firstWhere(
        (p) => p.startsWith(inicio) && p != palabra,
      );
      await enviar(tester, jugada);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('¡Ahora tienes 12 segundos!'), findsOneWidget);
    });

    testWidgets('no resalta si la letra no es el final de la palabra (JR-07)', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: PalabraAnterior(
            frase: 'Leo jugó «sol».',
            palabra: 'sol',
            inicio: 'b',
          ),
        ),
      );
      final texto = tester.widget<Text>(find.text('Leo jugó «sol».'));
      final partes = (texto.textSpan! as TextSpan).children!;
      expect((partes[1] as TextSpan).text, isEmpty);
    });

    testWidgets('3 letras caben con la letra al 200 % (RNF-14)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(720, 1280);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, hijo) => MediaQuery.withClampedTextScaling(
            minScaleFactor: 2,
            maxScaleFactor: 2,
            child: hijo!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => Column(
                children: [
                  LetraGrande(
                    'ñom',
                    style: Theme.of(context).textTheme.displayLarge,
                  ),
                  const AvisoDeEtapa('¡Ahora con hasta 3 letras!'),
                ],
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.bySemanticsLabel('Ñ O M'), findsOneWidget);
    });
  });

  testWidgets('de la pantalla de inicio al resultado y otra vez', (
    tester,
  ) async {
    tester.platformDispatcher.localesTestValue = const [Locale('es', 'MX')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(
      CadenaDePalabras(
        carga: await cargaLista(),
        sesion: sesionDePrueba(),
        perfiles: PerfilesFalsos(),
      ),
    );
    await tester.pumpAndSettle();
    // Los iconos son de Hugeicons, también la flecha para volver.
    expect(find.byType(HugeIcon), findsWidgets);
    expect(find.byType(Icon), findsNothing);

    // Empieza la partida sin pasar por otra pantalla. El diccionario de esta
    // prueba tiene dos palabras, así que basta con rendirse.
    await tester.tap(find.text('Jugar contra Leo'));
    for (var vez = 0; vez < 2; vez++) {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(PantallaPartida), findsOneWidget);
      expect(find.byType(LetraGrande), findsWidgets);
      expect(find.text('Leo'), findsOneWidget);
      await tester.tap(find.byTooltip('Rendirse'));
      await tester.pump(_segundo);
      await tester.tap(find.widgetWithText(FilledButton, 'Rendirse'));
      await tester.pumpAndSettle();
      expect(find.text('Ganó Leo'), findsOneWidget);
      if (vez == 0) await tester.tap(find.text('Jugar otra vez'));
    }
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
    Future<void> comprobar() async {
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    }

    await abrir(tester);
    await comprobar();
    await tester.tap(find.widgetWithText(FilledButton, 'C c'));
    await tester.pump(_segundo);
    await comprobar();
    await esperar(tester, find.text('Tu turno'));
    await comprobar();
    semantica.dispose();
  });
}
