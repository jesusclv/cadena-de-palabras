import 'dart:io';
import 'dart:typed_data';

import 'package:motor/motor.dart';
import 'package:preparar_diccionario/conjugacion.dart';
import 'package:preparar_diccionario/fuentes.dart';
import 'package:preparar_diccionario/lectores.dart';
import 'package:preparar_diccionario/preparacion.dart';
import 'package:test/test.dart';

/// RF-38: los archivos versionados en `assets/diccionario/`, no una muestra.
void main() {
  Uint8List leer(String nombre) =>
      File('../../assets/diccionario/$nombre').readAsBytesSync();
  Set<String> lista(String ruta) =>
      normalizarLista(leerLista(File(ruta).readAsStringSync()));

  final bytes = leer('diccionario.bin');
  final diccionario = DiccionarioCompacto(bytes);
  final comunes = ListaComun(leer('comunes.bin'));
  final palabras = diccionario.palabras.toList();

  test('la versión es la de fuentes.json (RF-26)', () {
    final version =
        RegistroDeFuentes.leer(File('fuentes.json')).versionDiccionario;
    expect(diccionario.version, version);
    expect(comunes.version, version);
  });

  test('cada palabra está normalizada y se puede jugar (JR-03, JR-04)', () {
    expect(palabras, hasLength(diccionario.cantidad));
    expect(
        palabras.where(
            (p) => normalizar(p) != p || p.length < longitudMinima),
        isEmpty);
  });

  test('no hay repetidas y la búsqueda encuentra todas (JR-05)', () {
    expect(palabras.toSet(), hasLength(palabras.length));
    expect(palabras.where((p) => !diccionario.contiene(p)), isEmpty);
  });

  test('la lista común es un subconjunto del diccionario (RF-38)', () {
    expect(comunes.palabras.where((p) => !diccionario.contiene(p)), isEmpty);
  });

  test('acepta los nombres obligatorios', () {
    for (final nombre in ['Lupita', 'Guadalupe', 'Itzel', 'Xóchitl', 'Ximena']) {
      expect(diccionario.contiene(normalizar(nombre)!), isTrue, reason: nombre);
    }
  });

  test('acepta palabras de los dos idiomas, plurales y verbos (3.3)', () {
    for (final palabra in [
      'casa', 'casas', 'canción', 'niño', 'español', 'corrimos', 'jitomate', //
      'chapulines', 'apple', 'apples', 'running', 'house',
    ]) {
      expect(diccionario.contiene(normalizar(palabra)!), isTrue,
          reason: palabra);
    }
  });

  test('rechaza lo que no es palabra', () {
    for (final palabra in ['xyz', 'casaa', 'asdf', 'zzz']) {
      expect(diccionario.contiene(palabra), isFalse, reason: palabra);
    }
  });

  test('contiene las listas propias completas', () {
    final propias = {
      ...lista('propias/palabras.txt'),
      ...lista('propias/nombres.txt'),
      ...lista('propias/verbos.txt').expand(conjugarRegular),
    };
    expect(propias.where((p) => !diccionario.contiene(p)), isEmpty);
  });

  test('no contiene insultos de odio (3.3)', () {
    expect(lista('exclusiones/odio.txt').where(diccionario.contiene), isEmpty);
  });

  test('el bot y las pistas no tienen groserías (3.3)', () {
    expect(comunes.palabras.toSet().intersection(lista('exclusiones/groserias.txt')),
        isEmpty);
  });

  test('cada letra tiene palabras para jugar (JR-07)', () {
    for (final letra in alfabeto) {
      expect(diccionario.contarPorInicial(letra), greaterThan(100),
          reason: letra);
    }
  });

  test('pesa y tarda en cargar menos que el límite (RNF-02, RNF-03)', () {
    expect(bytes.length, lessThan(40 * 1024 * 1024));
    final reloj = Stopwatch()..start();
    DiccionarioCompacto(leer('diccionario.bin'));
    ListaComun(leer('comunes.bin'));
    expect(reloj.elapsed, lessThan(const Duration(seconds: 2)));
  });
}
