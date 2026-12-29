import 'package:motor/motor.dart';
import 'package:test/test.dart';

import 'apoyo/diccionario_en_memoria.dart';

/// JR-04 y JR-05: validación de una palabra.
void main() {
  final diccionario = DiccionarioEnMemoria([
    'Lupita', 'apple', 'español', 'animal', 'año', 'ano', 'sol', 'ñandú', 'a', 'no', //
  ]);

  ResultadoValidacion validar(String entrada, String letra,
          [Set<String> usadas = const {}]) =>
      validarPalabra(
        entrada: entrada,
        inicioObjetivo: letra,
        diccionario: diccionario,
        usadas: usadas,
      );

  Matcher acepta(String palabra) =>
      isA<PalabraValida>().having((r) => r.palabra, 'palabra', palabra);
  Matcher rechaza(MotivoRechazo motivo) =>
      isA<PalabraRechazada>().having((r) => r.motivo, 'motivo', motivo);

  test('JR-04 a: la longitud mínima es la decisión de la sección 3.3', () {
    expect(longitudMinima, 1);
  });

  group('acepta', () {
    test('la palabra ya normalizada (JR-03)', () {
      expect(validar('  LUPITA ', 'l'), acepta('lupita'));
      expect(validar('Ñandú', 'ñ'), acepta('ñandu'));
    });

    test('una palabra de exactamente la longitud mínima (JR-04 a)', () {
      expect(validar('A', 'a'), acepta('a'));
      expect(validar('no', 'n'), acepta('no'));
    });

    test('año aunque ya se haya usado ano: son distintas', () {
      expect(validar('año', 'a', {'ano'}), acepta('año'));
    });
  });

  group('rechaza', () {
    test('JR-04 a: entradas vacías', () {
      expect(validar('', 's'), rechaza(MotivoRechazo.muyCorta));
      expect(validar('   ', 's'), rechaza(MotivoRechazo.muyCorta));
    });

    test('JR-04 b: caracteres fuera de a–z y ñ', () {
      expect(validar('sol3', 's'), rechaza(MotivoRechazo.caracteresInvalidos));
      expect(validar('sol sol', 's'), rechaza(MotivoRechazo.caracteresInvalidos));
    });

    test('JR-04 c: otra letra inicial, y n no es ñ', () {
      expect(validar('sol', 'a'), rechaza(MotivoRechazo.inicioIncorrecto));
      expect(validar('ñandú', 'n'), rechaza(MotivoRechazo.inicioIncorrecto));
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
    expect(validar('xyz', 's'), rechaza(MotivoRechazo.inicioIncorrecto));
    expect(validar('sol', 'a', {'sol'}), rechaza(MotivoRechazo.inicioIncorrecto));
  });

  test('pide varias letras; ignora los acentos, pero la ñ es otra letra', () {
    expect(validar('Lupita', 'lup'), acepta('lupita'));
    expect(validar('ESPAÑÓL', 'esp'), acepta('español'));
    expect(validar('ANIMAL', 'an'), acepta('animal'));
    expect(validar('animal', 'ap'), rechaza(MotivoRechazo.inicioIncorrecto));
    expect(validar('año', 'an'), rechaza(MotivoRechazo.inicioIncorrecto));
    expect(validar('ano', 'añ'), rechaza(MotivoRechazo.inicioIncorrecto));
  });

  test('rechaza un inicio sin normalizar o vacío', () {
    expect(() => validar('sol', 'S'), throwsArgumentError);
    expect(() => validar('sol', 'só'), throwsArgumentError);
    expect(() => validar('sol', ''), throwsArgumentError);
  });
}
