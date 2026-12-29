import 'dart:io';

import 'package:motor/motor.dart';
import 'package:preparar_diccionario/lectores.dart';
import 'package:preparar_diccionario/preparacion.dart';
import 'package:test/test.dart';

/// RF-38 y sección 3.3: las listas escritas a mano son jugables y no se
/// contradicen entre sí.
void main() {
  List<String> entradas(String ruta) =>
      leerLista(File(ruta).readAsStringSync()).toList();
  final listas = {
    for (final ruta in [
      'propias/nombres.txt',
      'propias/palabras.txt',
      'propias/verbos.txt',
      'propias/ingles.txt',
      'propias/comunes.txt',
      'propias/cortas.txt',
      'exclusiones/groserias.txt',
      'exclusiones/groserias_verbos.txt',
      'exclusiones/sexual.txt',
      'exclusiones/sexual_verbos.txt',
      'exclusiones/sensibles.txt',
      'exclusiones/sensibles_verbos.txt',
      'exclusiones/raras.txt',
      'exclusiones/infantiles.txt',
      'exclusiones/odio.txt',
    ])
      ruta: entradas(ruta),
  };

  for (final MapEntry(key: ruta, value: palabras) in listas.entries) {
    test('$ruta cumple JR-04 y no repite palabras', () {
      expect(normalizarLista(palabras), hasLength(palabras.length));
    });
  }

  test('ninguna lista propia agrega un insulto de odio', () {
    final odio = normalizarLista(listas['exclusiones/odio.txt']!);
    for (final ruta in listas.keys.where((r) => r.startsWith('propias/'))) {
      expect(normalizarLista(listas[ruta]!).intersection(odio), isEmpty,
          reason: ruta);
    }
  });

  test('las listas de palabras excluidas no se repiten entre sí', () {
    // Las de verbos sí pueden repetir un infinitivo de las otras.
    final todas = [
      for (final MapEntry(key: ruta, value: palabras) in listas.entries)
        if (ruta.startsWith('exclusiones/') && !ruta.endsWith('_verbos.txt'))
          ...normalizarLista(palabras),
    ];
    expect(todas.toSet(), hasLength(todas.length));
  });

  test('los nombres obligatorios están en la lista propia', () {
    expect(
        listas['propias/nombres.txt']!.map(normalizar),
        containsAll(['lupita', 'guadalupe', 'itzel', 'xochitl', 'ximena']));
  });
}
