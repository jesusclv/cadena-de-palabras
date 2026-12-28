import 'package:motor/motor.dart';
import 'package:test/test.dart';

import 'apoyo/diccionario_en_memoria.dart';

/// JR-04 y JR-05: validación de una palabra.
void main() {
  final diccionario = DiccionarioEnMemoria([
    'Lupita', 'apple', 'español', 'animal', 'año', 'ano', 'sol', 'ñandú', //
  ]);

  ResultadoValidacion validar(String entrada, String letra,
          [Set<String> usadas = const {}]) =>
      validarPalabra(
        entrada: entrada,
        letraObjetivo: letra,
        diccionario: diccionario,
        usadas: usadas,
      );

  Matcher acepta(String palabra) =>
      isA<PalabraValida>().having((r) => r.palabra, 'palabra', palabra);
  Matcher rechaza(MotivoRechazo motivo) =>
      isA<PalabraRechazada>().having((r) => r.motivo, 'motivo', motivo);

  test('JR-04 a: la longitud mínima es la decisión de la sección 3.3', () {
    expect(longitudMinima, 3);
  });

  group('acepta', () {
    test('la palabra ya normalizada (JR-03)', () {
      expect(validar('  LUPITA ', 'l'), acepta('lupita'));
      expect(validar('Ñandú', 'ñ'), acepta('ñandu'));
    });

    test('una palabra de exactamente la longitud mínima (JR-04 a)', () {
      expect(validar('sol', 's'), acepta('sol'));
    });

    test('año aunque ya se haya usado ano: son distintas', () {
      expect(validar('año', 'a', {'ano'}), acepta('año'));
    });
  });

  group('rechaza', () {
    test('JR-04 a: palabras cortas y entradas vacías', () {
      expect(validar('so', 's'), rechaza(MotivoRechazo.muyCorta));
      expect(validar('', 's'), rechaza(MotivoRechazo.muyCorta));
      expect(validar('   ', 's'), rechaza(MotivoRechazo.muyCorta));
    });

    test('JR-04 a: cuenta las letras después de normalizar', () {
      // "so" con acento combinable: 3 caracteres, pero 2 letras.
      expect(validar('so\u0301', 's'), rechaza(MotivoRechazo.muyCorta));
    });

    test('JR-04 b: caracteres fuera de a–z y ñ', () {
      expect(validar('sol3', 's'), rechaza(MotivoRechazo.caracteresInvalidos));
      expect(validar('sol sol', 's'), rechaza(MotivoRechazo.caracteresInvalidos));
    });

    test('JR-04 c: otra letra inicial, y n no es ñ', () {
      expect(validar('sol', 'a'), rechaza(MotivoRechazo.letraIncorrecta));
      expect(validar('ñandú', 'n'), rechaza(MotivoRechazo.letraIncorrecta));
    });

    test('JR-04 d: palabras que no están en el diccionario', () {
      expect(validar('solx', 's'), rechaza(MotivoRechazo.noEstaEnDiccionario));
    });

    test('JR-04 e: repetidas, aunque cambien mayúsculas o acentos', () {
      expect(validar('SÓL', 's', {'sol'}), rechaza(MotivoRechazo.repetida));
    });

    test('JR-05: animal vale una sola vez entre los dos idiomas', () {
      expect(validar('animal', 'a'), acepta('animal'));
      expect(validar('animal', 'a', {'animal'}), rechaza(MotivoRechazo.repetida));
    });
  });

  test('si fallan varias condiciones, informa la primera', () {
    expect(validar('x1', 's'), rechaza(MotivoRechazo.caracteresInvalidos));
    expect(validar('xy', 's'), rechaza(MotivoRechazo.muyCorta));
    expect(validar('xyz', 's'), rechaza(MotivoRechazo.letraIncorrecta));
    expect(validar('sol', 'a', {'sol'}), rechaza(MotivoRechazo.letraIncorrecta));
  });

  test('rechaza una letra objetivo fuera del alfabeto', () {
    expect(() => validar('sol', 'S'), throwsArgumentError);
    expect(() => validar('sol', ''), throwsArgumentError);
  });
}
