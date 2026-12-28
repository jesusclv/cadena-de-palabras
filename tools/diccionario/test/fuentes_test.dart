import 'dart:io';

import 'package:preparar_diccionario/fuentes.dart';
import 'package:test/test.dart';

/// RF-38: las descargas se verifican antes de usarlas.
void main() {
  late Directory carpeta;
  setUp(() => carpeta = Directory.systemTemp.createTempSync('fuentes'));
  tearDown(() => carpeta.deleteSync(recursive: true));

  test('acepta la suma registrada y rechaza otra', () async {
    File('${carpeta.path}/abc.txt').writeAsStringSync('abc');
    const suma =
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad';
    Fuente fuente(String sha256) =>
        Fuente(id: 'abc', ruta: 'abc.txt', sha256: sha256);
    expect(await verificar(fuente(suma), carpeta.path),
        '${carpeta.path}/abc.txt');
    await expectLater(verificar(fuente('0' * 64), carpeta.path),
        throwsA(isA<FuenteInvalida>()));
  });

  test('avisa si falta la descarga', () async {
    await expectLater(
        sumaDe('${carpeta.path}/nada'), throwsA(isA<FuenteInvalida>()));
  });

  test('la suma de una carpeta depende de los .txt y sus nombres', () async {
    File('${carpeta.path}/b.txt').writeAsStringSync('2');
    File('${carpeta.path}/a.txt').writeAsStringSync('1');
    final suma = await sumaDe(carpeta.path);
    File('${carpeta.path}/.DS_Store').writeAsStringSync('x');
    expect(await sumaDe(carpeta.path), suma);
    File('${carpeta.path}/a.txt').writeAsStringSync('3');
    expect(await sumaDe(carpeta.path), isNot(suma));
  });

  test('fuentes.json registra versión, licencia y suma de cada fuente', () {
    final registro = RegistroDeFuentes.leer(File('fuentes.json'));
    expect(registro.versionDiccionario, greaterThan(0));
    expect(registro.fuentes.map((f) => f.id), {
      'wikidata', 'scowl', 'ine', 'ssa', //
      'frecuencia_espanol', 'frecuencia_ingles', //
      'ngram_0', 'ngram_1', 'ngram_2',
    });
    for (final fuente in registro.fuentes) {
      expect(fuente.sha256, matches(RegExp(r'^[0-9a-f]{64}$')),
          reason: fuente.id);
    }
  });
}
