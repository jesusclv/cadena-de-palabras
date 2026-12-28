import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'app.dart';
import 'diccionario/carga_diccionario.dart';
import 'licencias/licencias.dart';

void main() {
  final carga = CargaDiccionario(() => leerDiccionarios(rootBundle));
  registrarLicencias(rootBundle);
  runApp(CadenaDePalabras(carga: carga));
  // Primero se ve la app y después se carga el diccionario (RF-25, RNF-01).
  WidgetsBinding.instance.addPostFrameCallback((_) => carga.iniciar());
}
