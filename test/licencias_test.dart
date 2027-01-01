/// Atribuciones obligatorias de docs/licencias_diccionario.md (RNF-12).
library;

import 'dart:io';

import 'package:cadena_de_palabras/app.dart';
import 'package:cadena_de_palabras/licencias/licencias.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'apoyo/diccionarios.dart';
import 'apoyo/perfiles.dart';
import 'apoyo/sesiones.dart';

void main() {
  final enlace = TestWidgetsFlutterBinding.ensureInitialized();

  Future<List<(String, String)>> leer(Locale idioma) async {
    enlace.platformDispatcher.localesTestValue = [idioma];
    addTearDown(enlace.platformDispatcher.clearLocalesTestValue);
    return [
      await for (final licencia in licenciasDelDiccionario(rootBundle))
        (
          licencia.packages.single,
          licencia.paragraphs.map((parrafo) => parrafo.text).join('\n'),
        ),
    ];
  }

  test('el texto de SCOWL es el original completo', () {
    // El archivo Copyright de scowl-2020.12.07.tar.gz.
    expect(
      sha256
          .convert(File('assets/licencias/scowl.txt').readAsBytesSync())
          .toString(),
      '283326a422e29c510e2ba6805518c418ce3c35ed1fadc3eec83d2da4f6c5a055',
    );
  });

  for (final (idioma, avisoScowl) in const [
    (Locale('es', 'MX'), 'Esta app usa una versión modificada de SCOWL'),
    (Locale('en', 'US'), 'This app uses a modified version of SCOWL'),
  ]) {
    test('están todas las fuentes en $idioma', () async {
      final licencias = await leer(idioma);
      expect(licencias, hasLength(5));

      // El aviso y el texto original van juntos en la lista, pero separados.
      final [(tituloAviso, aviso), (tituloOriginal, original), ...] = licencias;
      expect(tituloAviso, tituloOriginal);
      expect(aviso, startsWith(avisoScowl));
      expect(original, startsWith('The collective work is Copyright'));
      expect(original, isNot(contains(avisoScowl)));

      final todo = licencias.map((licencia) => licencia.$2).join('\n');
      for (final obligatorio in [
        'Copyright 2000-2018 by Kevin Atkinson',
        'WordNet 1.6 Copyright 1997 by Princeton University',
        'www.ine.es',
        'https://creativecommons.org/licenses/by/4.0/',
        'http://books.google.com/ngrams',
        'https://github.com/orgtre/google-books-ngram-frequency',
        'https://creativecommons.org/licenses/by/3.0/',
        'https://www.wikidata.org',
        'https://www.ssa.gov/oact/babynames/',
      ]) {
        expect(todo, contains(obligatorio));
      }
    });
  }

  test('en español son los textos aprobados', () async {
    // Las citas (`> `) del documento, sin saltos de línea.
    String plano(String texto) => texto.replaceAll(RegExp(r'\s+'), ' ').trim();
    final aprobados = plano(
      File('docs/licencias_diccionario.md')
          .readAsLinesSync()
          .where((linea) => linea.startsWith('> '))
          .map((linea) => linea.substring(2))
          .join(' '),
    );
    final licencias = await leer(const Locale('es', 'MX'));
    // Todos menos el original de SCOWL, que se comprueba completo arriba.
    final mostrados = [
      for (final (_, texto) in licencias)
        if (!texto.startsWith('The collective work')) texto,
    ];
    expect(plano(mostrados.join(' ')), aprobados);
  });

  testWidgets('se abren desde la pantalla de inicio', (tester) async {
    LicenseRegistry.reset();
    addTearDown(LicenseRegistry.reset);
    registrarLicencias(rootBundle);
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
    await tester.tap(find.text('Licencias'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();
    expect(find.text('INE (nombres en español)'), findsOneWidget);
    await tester.tap(find.text('INE (nombres en español)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('www.ine.es'), findsOneWidget);
  });
}
