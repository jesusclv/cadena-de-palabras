import 'dart:io';

import 'package:preparar_diccionario/apodos.dart';
import 'package:test/test.dart';

/// RF-02, R-13: el filtro versionado corresponde a las listas revisadas.
void main() {
  test('el filtro de apodos está al día', () {
    final filtro = filtroDeApodos(
        (nombre) => File('exclusiones/$nombre.txt').readAsStringSync());
    expect(File('../../assets/diccionario/apodos.txt').readAsStringSync(), filtro,
        reason: 'Ejecuta: dart run bin/apodos.dart');
  });

  test('une las listas y conjuga los verbos', () {
    final palabras = filtroDeApodos((nombre) => switch (nombre) {
          'groserias' => '# Comentario\nCoño caca',
          'groserias_verbos' => 'cagar',
          _ => '',
        }).trimRight().split('\n');
    expect(palabras, containsAll(['coño', 'caca', 'cagando']));
    expect(palabras, orderedEquals([...palabras]..sort()));
  });
}
