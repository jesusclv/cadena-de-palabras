import 'package:motor/motor.dart';
import 'package:test/test.dart';

import 'apoyo/diccionario_en_memoria.dart';

/// JR-06 y JR-07: siguiente letra objetivo.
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
      expect(letrasViables(diccionario: diccionario, usadas: {}), ['b', 'ñ', 'z']);
    });

    test('descuenta las usadas', () {
      final diccionario =
          DiccionarioEnMemoria([...palabrasCon('b', 6), ...palabrasCon('c', 5)]);
      expect(letrasViables(diccionario: diccionario, usadas: {'baa', 'caa'}), ['b']);
    });

    test('no descuenta usadas que no están en el diccionario', () {
      final diccionario = DiccionarioEnMemoria(palabrasCon('b', 5));
      expect(letrasViables(diccionario: diccionario, usadas: {'bzzz'}), ['b']);
    });

    test('RF-34: el umbral se puede cambiar', () {
      final diccionario =
          DiccionarioEnMemoria([...palabrasCon('b', 1), ...palabrasCon('c', 2)]);
      expect(letrasViables(diccionario: diccionario, usadas: {}, umbral: 1), ['b', 'c']);
      expect(letrasViables(diccionario: diccionario, usadas: {}, umbral: 2), ['c']);
    });
  });

  group('siguienteLetra', () {
    String? siguiente(String palabra, Diccionario diccionario,
            [Set<String> usadas = const {}]) =>
        siguienteLetra(
          palabra: palabra,
          diccionario: diccionario,
          usadas: usadas,
          semilla: semilla,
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
          letraObjetivo: letra,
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
        siguienteLetra(
          palabra: 'sol',
          diccionario: diccionario,
          usadas: {},
          semilla: semilla,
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
}
