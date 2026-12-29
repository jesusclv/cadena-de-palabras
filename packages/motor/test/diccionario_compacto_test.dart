import 'dart:typed_data';

import 'package:motor/motor.dart';
import 'package:test/test.dart';

import 'apoyo/diccionario_en_memoria.dart';

/// RNF-03 y RF-38: formato compacto del diccionario y de la lista común.
void main() {
  const palabras = [
    'nube', 'ñandu', 'ñoño', 'zorro', 'año', 'ano', 'anos', 'casa', 'cas', //
    'casas', 'ola', 'sol',
  ];
  Uint8List codificar([Iterable<String> lista = palabras]) =>
      codificarDiccionario(lista, version: 7);

  group('DiccionarioCompacto', () {
    final diccionario = DiccionarioCompacto(codificar());

    test('conserva la versión y las palabras, con la ñ después de la z', () {
      expect(diccionario.version, 7);
      expect(diccionario.cantidad, palabras.length);
      expect(diccionario.palabras, [
        'ano', 'anos', 'año', 'cas', 'casa', 'casas', 'nube', 'ola', 'sol', //
        'zorro', 'ñandu', 'ñoño',
      ]);
    });

    test('encuentra todas las palabras y ninguna otra', () {
      for (final palabra in palabras) {
        expect(diccionario.contiene(palabra), isTrue, reason: palabra);
      }
      for (final otra in ['', 'a', 'casasa', 'ca', 'zzz', 'aaa', 'ñu', 'año漢', 'Casa']) {
        expect(diccionario.contiene(otra), isFalse, reason: otra);
      }
    });

    test('JR-07: cuenta igual que el diccionario en memoria', () {
      final enMemoria = DiccionarioEnMemoria(palabras);
      for (final inicio in [
        ...alfabeto,
        for (final palabra in palabras)
          for (var n = 2; n <= palabra.length; n++) palabra.substring(0, n),
        'zz', 'ñz', 'casasa', 'aña', //
      ]) {
        expect(diccionario.contarPorInicio(inicio),
            enMemoria.contarPorInicio(inicio),
            reason: inicio);
      }
      expect(() => diccionario.contarPorInicio(''), throwsArgumentError);
    });

    test('lee una vista que no empieza en una posición múltiplo de 4', () {
      final original = codificar();
      final corrido = Uint8List(original.length + 1)..setAll(1, original);
      final vista = DiccionarioCompacto(Uint8List.sublistView(corrido, 1));
      expect(vista.contiene('zorro'), isTrue);
      expect(vista.contarPorInicio('c'), 3);
    });

    test('admite un diccionario vacío', () {
      final vacio = DiccionarioCompacto(codificar([]));
      expect(vacio.cantidad, 0);
      expect(vacio.contiene('sol'), isFalse);
      expect(vacio.contarPorInicio('s'), 0);
    });

    test('JR-04 a: admite palabras de 1 y 2 letras', () {
      final cortas = DiccionarioCompacto(codificar(['a', 'an', 'ano', 'y']));
      expect(cortas.contiene('a'), isTrue);
      expect(cortas.contiene('an'), isTrue);
      expect(cortas.contiene('n'), isFalse);
      expect(cortas.contarPorInicio('a'), 3);
      expect(cortas.contarPorInicio('y'), 1);
    });

    test('el mismo contenido produce los mismos bytes, en cualquier orden', () {
      expect(codificar(palabras.reversed), codificar());
    });
  });

  group('codificarDiccionario rechaza', () {
    test('palabras sin normalizar o cortas', () {
      expect(() => codificar(['Árbol']), throwsArgumentError);
      expect(() => codificar(['a' * (longitudMinima - 1)]), throwsArgumentError);
    });
  });

  group('lectura rechaza', () {
    test('otra firma, otro formato o un archivo dañado', () {
      final bytes = codificar();
      expect(() => ListaComun(bytes), throwsFormatException);
      expect(() => DiccionarioCompacto(Uint8List(3)), throwsFormatException);
      expect(() => DiccionarioCompacto(Uint8List.sublistView(bytes, 0, 30)),
          throwsFormatException);
      expect(
          () => DiccionarioCompacto(
              Uint8List.sublistView(bytes, 0, bytes.length - 1)),
          throwsFormatException);
      final otroFormato = Uint8List.fromList(bytes)..[4] = 99;
      expect(() => DiccionarioCompacto(otroFormato), throwsFormatException);
    });
  });

  group('ListaComun', () {
    final lista = ListaComun(codificarListaComun(
        {'casa': 1, 'cama': 1, 'cofre': 3, 'ñandu': 2},
        version: 7));

    test('JR-16: guarda el rango de cada palabra', () {
      expect(lista.version, 7);
      expect(lista.cantidad, 4);
      expect(lista.palabras, ['cama', 'casa', 'cofre', 'ñandu']);
      expect(lista.rangoDe('casa'), 1);
      expect(lista.rangoDe('ñandu'), 2);
      expect(lista.rangoDe('perro'), isNull);
    });

    test('JR-07: busca y cuenta por inicio, sin importar el rango', () {
      expect(lista.contiene('cofre'), isTrue);
      expect(lista.contiene('perro'), isFalse);
      expect(lista.contarPorInicio('c'), 3);
      expect(lista.contarPorInicio('ca'), 2);
      expect(lista.contarPorInicio('ña'), 1);
      expect(lista.contarPorInicio('na'), 0);
    });

    test('JR-16: filtra por letra y rango', () {
      expect(lista.palabrasCon('c', rango: 1), ['cama', 'casa']);
      expect(lista.palabrasCon('c', rango: 3), ['cofre']);
      expect(lista.palabrasCon('z', rango: 1), isEmpty);
    });

    test('JR-16: no admite palabras de menos de 3 letras', () {
      expect(longitudMinimaComun, 3);
      expect(() => codificarListaComun({'no': 1}, version: 1),
          throwsArgumentError);
    });

    test('rechaza rangos fuera de 1 a 3', () {
      expect(() => codificarListaComun({'casa': 0}, version: 1), throwsArgumentError);
      expect(() => codificarListaComun({'casa': 4}, version: 1), throwsArgumentError);
    });
  });
}
