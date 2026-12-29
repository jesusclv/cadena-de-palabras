import 'package:motor/motor.dart';
import 'package:test/test.dart';

import 'apoyo/diccionario_en_memoria.dart';

/// JR-06 y JR-07: con qué debe empezar la siguiente palabra.
void main() {
  // Primera salida del generador con esta semilla: 1144304738
  // (test_vectors/jr18.json, "semilla en cero, todas las letras").
  const semilla = Semilla(ultimaEscrituraMs: 0, seq: 0);

  /// [cantidad] palabras inventadas que empiezan con [letra] y terminan en a.
  List<String> palabrasCon(String letra, int cantidad) =>
      [for (var i = 0; i < cantidad; i++) '$letra${alfabeto[i]}a'];

  group('letrasViables (JR-07)', () {
    test('5 palabras sin usar bastan y 4 no, en el orden del alfabeto', () {
      final diccionario = DiccionarioEnMemoria([
        ...palabrasCon('z', 5), ...palabrasCon('ñ', 5), //
        ...palabrasCon('n', 4), ...palabrasCon('b', 6),
      ]);
      expect(letrasViables(diccionario: diccionario, usadas: {}, umbral: 5), ['b', 'ñ', 'z']);
    });

    test('descuenta las usadas', () {
      final diccionario =
          DiccionarioEnMemoria([...palabrasCon('b', 6), ...palabrasCon('c', 5)]);
      expect(letrasViables(diccionario: diccionario, usadas: {'baa', 'caa'}, umbral: 5), ['b']);
    });

    test('no descuenta usadas que no están en el diccionario', () {
      final diccionario = DiccionarioEnMemoria(palabrasCon('b', 5));
      expect(letrasViables(diccionario: diccionario, usadas: {'bzzz'}, umbral: 5), ['b']);
    });

    test('RF-34: el umbral se puede cambiar', () {
      final diccionario =
          DiccionarioEnMemoria([...palabrasCon('b', 1), ...palabrasCon('c', 2)]);
      expect(letrasViables(diccionario: diccionario, usadas: {}, umbral: 1), ['b', 'c']);
      expect(letrasViables(diccionario: diccionario, usadas: {}, umbral: 2), ['c']);
    });
  });

  group('siguienteInicio con 1 letra', () {
    String? siguiente(String palabra, Diccionario diccionario,
            [Set<String> usadas = const {}]) =>
        siguienteInicio(
          palabra: palabra,
          letras: 1,
          diccionario: diccionario,
          comunes: diccionario,
          usadas: usadas,
          semilla: semilla,
          minimoConVarias: 15,
          umbral: 5,
        );

    test('JR-06: es la última letra si es viable', () {
      final diccionario = DiccionarioEnMemoria([
        'sol', 'otoñ', ...palabrasCon('l', 5), ...palabrasCon('ñ', 5), //
      ]);
      expect(siguiente('sol', diccionario), 'l');
      expect(siguiente('otoñ', diccionario), 'ñ');
    });

    test('ejemplo de la sección 3.2: Lupita → a, apple → e, español → l', () {
      final diccionario = DiccionarioEnMemoria([
        'Lupita', 'apple', 'español', //
        for (final letra in ['a', 'e', 'l']) ...palabrasCon(letra, 5),
      ]);
      final usadas = <String>{};
      var letra = 'l';
      for (final (entrada, esperada) in [('Lupita', 'a'), ('apple', 'e'), ('español', 'l')]) {
        final resultado = validarPalabra(
          entrada: entrada,
          inicioObjetivo: letra,
          diccionario: diccionario,
          usadas: usadas,
        );
        final palabra = (resultado as PalabraValida).palabra;
        letra = siguiente(palabra, diccionario, usadas)!;
        expect(letra, esperada);
        usadas.add(palabra);
      }
    });

    test('JR-07: la palabra recién jugada cuenta como usada, esté o no en usadas', () {
      // Con "aba" quedan 4 palabras sin usar con a; la única viable es b.
      final diccionario =
          DiccionarioEnMemoria([...palabrasCon('a', 5), ...palabrasCon('b', 5)]);
      expect(siguiente('aba', diccionario), 'b');
      expect(siguiente('aba', diccionario, {'aba'}), 'b');
    });

    test('JR-07: la letra de respaldo sale de JR-18 y no depende del orden', () {
      // Viables ordenadas: b, c, ñ. 1144304738 mod 3 = 2 → ñ.
      final palabras = [
        'sol', ...palabrasCon('ñ', 5), ...palabrasCon('c', 6), ...palabrasCon('b', 6), //
      ];
      final unTelefono = siguiente('sol', DiccionarioEnMemoria(palabras), {'baa', 'caa'});
      final otroTelefono =
          siguiente('sol', DiccionarioEnMemoria(palabras.reversed), {'caa', 'baa'});
      expect(unTelefono, 'ñ');
      expect(otroTelefono, 'ñ');
    });

    test('JR-14: sin letras viables devuelve null', () {
      expect(siguiente('sol', DiccionarioEnMemoria(['sol'])), isNull);
    });

    test('RF-34: respeta el umbral indicado', () {
      final diccionario = DiccionarioEnMemoria(['sol', 'luz']);
      expect(
        siguienteInicio(
          palabra: 'sol',
          letras: 1,
          diccionario: diccionario,
          comunes: diccionario,
          usadas: {},
          semilla: semilla,
          minimoConVarias: 15,
          umbral: 1,
        ),
        'l',
      );
    });

    test('rechaza palabras vacías o sin normalizar', () {
      final diccionario = DiccionarioEnMemoria(['sol']);
      expect(() => siguiente('', diccionario), throwsArgumentError);
      expect(() => siguiente('SOL', diccionario), throwsArgumentError);
    });
  });

  group('siguienteInicio con varias letras (JR-06, JR-07)', () {
    /// [cantidad] palabras inventadas que empiezan con [inicio].
    List<String> con(String inicio, int cantidad) =>
        [for (var i = 0; i < cantidad; i++) '$inicio${alfabeto[i]}z'];

    String? siguiente(String palabra, int letras, List<String> palabras,
            {Set<String> usadas = const {}, List<String>? comunes}) =>
        siguienteInicio(
          palabra: palabra,
          letras: letras,
          diccionario: DiccionarioEnMemoria(palabras),
          comunes: DiccionarioEnMemoria(comunes ?? palabras),
          usadas: usadas,
          semilla: semilla,
          minimoConVarias: 15,
          umbral: 1,
        );

    test('pide las últimas 2 o 3 letras si hay 15 palabras sin usar', () {
      final palabras = [...con('asa', 15), ...con('sa', 15)];
      expect(siguiente('casa', 3, palabras), 'asa');
      expect(siguiente('casa', 2, palabras), 'sa');
      expect(siguiente('casa', 1, palabras), 'a');
    });

    test('con 14 pide una letra menos: de 3 a 2 y de 2 a 1', () {
      expect(siguiente('casa', 3, [...con('asa', 14), ...con('sa', 15)]), 'sa');
      expect(siguiente('casa', 3, [...con('asa', 14), ...con('sa', 14)]), 'a');
      expect(siguiente('casa', 2, [...con('sa', 14), 'ala']), 'a');
    });

    test('las usadas no cuentan, tampoco la recién jugada', () {
      final palabras = [...con('sa', 15), 'ala'];
      expect(siguiente('casa', 2, palabras), 'sa');
      expect(siguiente('casa', 2, palabras, usadas: {palabras.first}), 'a');
      // «sasa» empieza y termina con sa: al jugarla quedan 14.
      expect(siguiente('sasa', 2, [...con('sa', 14), 'sasa', 'ala']), 'a');
    });

    test('solo cuentan las comunes, y solo las comunes se descuentan', () {
      final comunes = con('sa', 15);
      final palabras = [...comunes, ...con('asa', 20), 'sapito', 'ala'];
      expect(siguiente('casa', 3, palabras, comunes: comunes), 'sa');
      expect(
          siguiente('casa', 3, palabras, comunes: comunes, usadas: {'sapito'}),
          'sa');
      expect(
          siguiente('casa', 3, palabras,
              comunes: comunes, usadas: {comunes.first}),
          'a');
      expect(siguiente('casa', 3, palabras, comunes: []), 'a');
    });

    test('con 1 letra basta una palabra', () {
      expect(siguiente('casa', 3, ['ala']), 'a');
      expect(siguiente('casa', 3, ['ala', 'bola'], usadas: {'ala'}), 'b');
    });

    test('una palabra corta no puede pedir más letras de las que tiene', () {
      expect(siguiente('yo', 3, con('yo', 15)), 'yo');
      expect(siguiente('y', 3, con('y', 2)), 'y');
    });

    test('la ñ es distinta de la n (JR-03)', () {
      final palabras = [...con('no', 15), ...con('ño', 14), 'oso'];
      expect(siguiente('año', 2, palabras), 'o');
      expect(siguiente('mano', 2, palabras), 'no');
      expect(siguiente('año', 2, [...palabras, 'ñoño']), 'ño');
    });
  });
}
