import 'dart:convert';
import 'dart:io';

import 'package:motor/motor.dart';
import 'package:test/test.dart';

/// RNF-19: JR-18 reproduce exactamente los vectores generados en TypeScript.
void main() {
  // `dart test` se ejecuta desde packages/motor.
  final archivo = File('../../test_vectors/jr18.json');
  final datos = jsonDecode(archivo.readAsStringSync()) as Map<String, dynamic>;
  final casos = (datos['casos'] as List<dynamic>).cast<Map<String, dynamic>>();

  test('hay vectores compartidos de JR-18', () {
    expect(casos.length, greaterThanOrEqualTo(10));
  });

  for (final caso in casos) {
    final datosSemilla = caso['semilla'] as Map<String, dynamic>;
    final semilla = Semilla(
      ultimaEscrituraMs: datosSemilla['ultimaEscrituraMs'] as int,
      seq: datosSemilla['seq'] as int,
    );
    final viables = (caso['viables'] as List<dynamic>).cast<String>();
    final primeras = (caso['primerasSalidas'] as List<dynamic>).cast<int>();

    test('JR-18: ${caso['nota']}', () {
      expect(seed32(semilla), caso['seed32'] as int, reason: 'seed32');

      final generador = Mulberry32(seed32(semilla));
      final salidas = [for (var i = 0; i < primeras.length; i++) generador.siguiente()];
      expect(salidas, primeras, reason: 'mulberry32');

      expect(
        opcionesDeLetra(semilla, viables),
        (caso['opciones'] as List<dynamic>).cast<String>(),
        reason: 'opciones',
      );
      expect(letraDeRespaldo(semilla, viables), caso['respaldo'] as String?,
          reason: 'respaldo');
    });
  }

  test('imul32 coincide con Math.imul en valores límite', () {
    expect(imul32(0xFFFFFFFF, 0xFFFFFFFF), 1);
    expect(imul32(0x80000000, 2), 0);
    expect(imul32(0x9E3779B9, 1), 0x9E3779B9);
  });

  test('rechaza letras fuera del alfabeto', () {
    expect(
      () => opcionesDeLetra(const Semilla(ultimaEscrituraMs: 1, seq: 1), ['á']),
      throwsArgumentError,
    );
  });

  test('rechaza semillas negativas', () {
    expect(
      () => seed32(const Semilla(ultimaEscrituraMs: -1, seq: 0)),
      throwsArgumentError,
    );
  });
}
