import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:motor/motor.dart';

import 'apodo.dart';

const _ruta = 'assets/diccionario/apodos.txt'; // no-visible: ruta

/// Lee el filtro de apodos que genera la herramienta de RF-38. Sin el
/// [diccionario] también sirve, pero rechaza algunas palabras inocentes.
Future<FiltroApodos> leerFiltroApodos(
  AssetBundle paquete, {
  Diccionario? diccionario,
}) async {
  final bytes = await paquete.load(_ruta);
  return FiltroApodos(
    const LineSplitter().convert(utf8.decode(Uint8List.sublistView(bytes))),
    esPalabra: diccionario?.contiene,
  );
}
