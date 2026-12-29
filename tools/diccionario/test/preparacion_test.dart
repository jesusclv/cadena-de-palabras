import 'package:preparar_diccionario/ngram.dart';
import 'package:preparar_diccionario/preparacion.dart';
import 'package:test/test.dart';

/// RF-38: unión, filtros y rangos.
void main() {
  test('la unión normaliza, quita repetidas y cuenta los rechazos', () {
    final union = Union()
      ..agregar('uno', ['Árbol', 'arbol', 'a priori', 'ÑANDÚ'])
      ..agregar('dos', ['árbol', 'sol']);
    expect(union.palabras, {'arbol', 'ñandu', 'sol'});
    expect(union.aportes, {'uno': 2, 'dos': 1});
    expect(union.rechazos, {
      'uno': {'caracteres inválidos': 1},
    });
  });

  test('JR-04 a: de 1 y 2 letras solo entran las revisadas', () {
    final union = Union(cortas: {'y', 'yo'})
      ..agregar('uno', ['Yo', 'y', 'kg', 'b', 'sol']);
    expect(union.palabras, {'yo', 'y', 'sol'});
    expect(union.rechazos, {
      'uno': {'corta sin revisar': 2},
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
    expect(() => normalizarLista(['']), throwsFormatException);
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
    final frecuencias = ['Que', 'no', 'casa', 'mala', 'perro', 'gato', 'casa', //
      'rareza', 'mesa', 'silla'];
    final comunes = clasificar(
      frecuencias,
      diccionario: {'que', 'no', 'casa', 'mala', 'perro', 'gato', 'mesa', 'silla'},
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

  test('completa el femenino y los plurales de un participio, sin adivinarlo',
      () {
    expect(completarParticipios(['escrito', 'hecho', 'roto', 'dicho', 'puesto']), {
      'escrita', 'escritos', 'escritas', 'hecha', 'hechos', 'hechas', //
      'rota', 'rotos', 'rotas', 'dicha', 'dichos', 'dichas', //
      'puesta', 'puestos', 'puestas',
    });
    expect(completarParticipios(['tocada', 'tocados']), isEmpty);
  });

  test('acepta el infinitivo con -se de los verbos conocidos (3.3)', () {
    expect(
        infinitivosConSe(const [
          Frecuencia('quejarse', 'quejarse', 1000, 0),
          Frecuencia('nadarse', 'nadarse', 999, 5000),
          Frecuencia('conversarse', 'conversarse', 5000, 0),
          Frecuencia('verse', 'verse', 5000, 0),
          Frecuencia('marse', 'marse', 5000, 0),
          Frecuencia('quejarme', 'quejarme', 5000, 0),
          Frecuencia('quejandose', 'quejándose', 5000, 0),
        ], palabras: {
          'quejar', 'quejaba', 'nadar', 'nadaba', 'ver', 'veia', 'mar', //
          'quejando',
        }, minimo: 1000),
        {'quejarse', 'verse'});
  });

  test('el infinitivo con -se tiene el trato del verbo excluido', () {
    expect(conInfinitivosEnSe({'suicidar', 'suicida'}),
        {'suicidar', 'suicidarse', 'suicida'});
  });

  test('JR-16: informa las letras con pocas palabras comunes', () {
    final comunes = {
      for (var i = 0; i < minimoDeComunes; i++) 'a${'b' * i}a',
      'xilofono', 'ñandu', //
    };
    expect(
        letrasEscasas(comunes, diccionario: {...comunes, 'relax', 'bebe'}),
        // En la a hay suficientes, y ninguna palabra termina en ñ.
        {'e': 0, 'o': 0, 'u': 0, 'x': 1});
  });
}
