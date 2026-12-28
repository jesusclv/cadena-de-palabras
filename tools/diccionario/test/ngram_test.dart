import 'dart:convert';

import 'package:preparar_diccionario/ngram.dart';
import 'package:test/test.dart';

/// RF-38: lectura de Google Books Ngram.
void main() {
  Future<Map<String, Conteo>> leer(String texto, {int corte = 7}) async {
    final bytes = utf8.encode(texto);
    final conteos = <String, Conteo>{};
    // En trozos, para que las líneas y las letras queden partidas.
    await leerNgram(
        Stream.fromIterable([
          for (var i = 0; i < bytes.length; i += corte)
            bytes.sublist(i, i + corte > bytes.length ? bytes.length : i + corte),
        ]),
        conteos);
    return conteos;
  }

  test('suma desde 2010 y une acentos y mayúsculas', () async {
    final conteos = await leer('canción\t2009,900,1\t2010,5,2\t2019,7,3\n'
        'cancion\t2015,2,1\nCanción\t2012,4,1\ncasa\t1999,8,1\n');
    expect(conteos.keys, ['cancion']);
    final cancion = conteos['cancion']!;
    expect((cancion.minusculas, cancion.mayusculas, cancion.forma),
        (14, 4, 'canción'));
  });

  test('descarta etiquetas, cifras, signos y palabras cortas', () async {
    final conteos = await leer('casa_NOUN\t2012,9,1\n1984\t2012,9,1\n'
        "d'or\t2012,9,1\nde\t2012,9,1\nniño\t2012,9,1");
    expect(conteos.keys, ['niño']);
  });

  test('el resumen va por frecuencia y se vuelve a leer igual', () async {
    final conteos = await leer(
        'mesa\t2012,30,1\nárbol\t2012,50,1\nzxq\t2012,3,1\nahí\t2012,30,1\n');
    final resumen = leerResumen(escribirResumen(conteos, minimo: 20));
    expect(resumen.map((f) => (f.palabra, f.forma, f.minusculas)),
        [('arbol', 'árbol', 50), ('ahi', 'ahí', 30), ('mesa', 'mesa', 30)]);
    expect(() => leerResumen('mal\n'), throwsFormatException);
  });

  test('unir suma dos partes y conserva la forma más usada', () async {
    final a = (await leer('cafe\t2012,2,1\n'))['cafe']!;
    a.unir((await leer('café\t2012,9,1\nCafé\t2012,1,1\n'))['cafe']!);
    expect((a.minusculas, a.mayusculas, a.forma), (11, 1, 'café'));
  });
}
