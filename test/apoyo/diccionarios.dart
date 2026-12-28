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

/// Un diccionario con cuatro letras viables (a, c, e, n), así que las opciones
/// de JR-02 son siempre esas cuatro. Trae `caña` y palabras de 4 letras como
/// `cbaa`: inicial, consonante, a y final.
DiccionarioCompacto diccionarioDePartida() => DiccionarioCompacto(
  codificarDiccionario({
    'caña': 200,
    for (final inicial in 'acen'.split(''))
      for (final media in 'bdfghjklm'.split(''))
        for (final ultima in 'acen'.split('')) '$inicial${media}a$ultima': 100,
  }, version: 1),
);
