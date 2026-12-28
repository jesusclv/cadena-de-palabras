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
      'exclusiones/groserias.txt',
      'exclusiones/groserias_verbos.txt',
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

  test('las dos listas de exclusión no se repiten', () {
    expect(
        normalizarLista(listas['exclusiones/odio.txt']!).intersection(
            normalizarLista(listas['exclusiones/groserias.txt']!)),
        isEmpty);
  });

  test('los nombres obligatorios están en la lista propia', () {
    expect(
        listas['propias/nombres.txt']!.map(normalizar),
        containsAll(['lupita', 'guadalupe', 'itzel', 'xochitl', 'ximena']));
  });
}
