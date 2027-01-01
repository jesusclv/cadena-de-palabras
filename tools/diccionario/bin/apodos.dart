import 'dart:io';

import 'package:preparar_diccionario/apodos.dart';

/// Escribe el filtro de apodos (RF-02). No necesita las descargas de `fuentes/`.
void main() {
  final filtro = filtroDeApodos(
      (nombre) => File('exclusiones/$nombre.txt').readAsStringSync());
  File('../../assets/diccionario/apodos.txt').writeAsStringSync(filtro);
  print('${filtro.split('\n').length - 1} palabras');
}
