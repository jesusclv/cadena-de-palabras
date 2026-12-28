import 'package:cadena_de_palabras/diccionario/carga_diccionario.dart';
import 'package:motor/motor.dart';

/// Diccionarios de unas pocas palabras, para no leer los reales.
Diccionarios diccionariosDePrueba({int version = 1, int? versionComunes}) =>
    Diccionarios(
      completo: DiccionarioCompacto(
        codificarDiccionario({'casa': 200, 'apple': 200}, version: version),
      ),
      comunes: ListaComun(
        codificarListaComun({'casa': 1}, version: versionComunes ?? version),
      ),
    );

/// Una carga que ya terminó.
Future<CargaDiccionario> cargaLista() async {
  final carga = CargaDiccionario(() async => diccionariosDePrueba());
  await carga.iniciar();
  return carga;
}
