import 'package:preparar_diccionario/preparacion.dart';
import 'package:test/test.dart';

/// RF-38: unión, filtros y rangos.
void main() {
  test('la unión normaliza, quita repetidas y cuenta los rechazos', () {
    final union = Union()
      ..agregar('uno', ['Árbol', 'arbol', 'yo', 'a priori', 'ÑANDÚ'])
      ..agregar('dos', ['árbol', 'sol']);
    expect(union.palabras, {'arbol', 'ñandu', 'sol'});
    expect(union.aportes, {'uno': 2, 'dos': 1});
    expect(union.rechazos, {
      'uno': {'muy corta': 1, 'caracteres inválidos': 1},
    });
  });

  test('sección 3.3: la exclusión quita solo la palabra exacta', () {
    final union = Union()..agregar('uno', ['malo', 'maloso', 'bueno']);
    expect(union.excluir(['Malo', 'ausente']), {'malo'});
    expect(union.palabras, {'maloso', 'bueno'});
  });

  test('las listas escritas a mano no admiten errores', () {
    expect(normalizarLista(['Xóchitl', 'jitomate']), {'xochitl', 'jitomate'});
    expect(() => normalizarLista(['dos palabras']), throwsFormatException);
    expect(() => normalizarLista(['yo']), throwsFormatException);
  });

  test('los nombres suman las fuentes antes de aplicar el mínimo', () {
    expect(
      nombresFrecuentes([
        {'XOCHITL': 400, 'ANA': 999, "D'ASIS": 5000},
        {'Xóchitl': 600},
      ], minimo: 1000),
      {'xochitl'},
    );
  });

  group('JR-16: rangos de frecuencia', () {
    final frecuencias = ['Que', 'de', 'casa', 'mala', 'perro', 'gato', 'casa', //
      'rareza', 'mesa', 'silla'];
    final comunes = clasificar(
      frecuencias,
      diccionario: {'que', 'casa', 'mala', 'perro', 'gato', 'mesa', 'silla'},
      excluidas: {'mala'},
    );

    test('divide en tres partes iguales por frecuencia', () {
      expect(comunes.rangos,
          {'que': 1, 'casa': 1, 'perro': 2, 'gato': 2, 'mesa': 3, 'silla': 3});
    });

    test('informa las frecuentes que faltan, sin las excluidas', () {
      expect(comunes.faltantes, ['rareza']);
    });

    test('JR-05: una palabra de los dos idiomas toma el rango más frecuente', () {
      expect(
        unirRangos([
          {'animal': 2, 'casa': 1},
          {'animal': 1, 'house': 3},
        ]),
        {'animal': 1, 'casa': 1, 'house': 3},
      );
    });
  });
}
