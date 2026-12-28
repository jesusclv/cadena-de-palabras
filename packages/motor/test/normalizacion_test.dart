import 'dart:convert';
import 'dart:io';

import 'package:motor/motor.dart';
import 'package:test/test.dart';

/// RNF-20: la normalización pasa la tabla compartida de casos.
void main() {
  // `dart test` se ejecuta desde packages/motor.
  final archivo = File('../../test_vectors/normalizacion.json');
  final datos = jsonDecode(archivo.readAsStringSync()) as Map<String, dynamic>;
  final casos = (datos['casos'] as List<dynamic>).cast<Map<String, dynamic>>();

  test('hay casos de normalización', () {
    expect(casos.length, greaterThanOrEqualTo(40));
  });

  for (final caso in casos) {
    final entrada = caso['entrada'] as String;
    final esperado = caso['esperado'] as String?;
    test('JR-03: ${caso['nota']}', () {
      expect(normalizar(entrada), esperado);
    });
  }

  test('normalizar es idempotente en las salidas válidas', () {
    for (final caso in casos) {
      final esperado = caso['esperado'] as String?;
      if (esperado != null) expect(normalizar(esperado), esperado);
    }
  });
}
