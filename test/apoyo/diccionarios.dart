import 'dart:math';

import 'package:cadena_de_palabras/diccionario/carga_diccionario.dart';
import 'package:motor/motor.dart';

/// Diccionarios de unas pocas palabras, para no leer los reales.
Diccionarios diccionariosDePrueba({int version = 1, int? versionComunes}) =>
    Diccionarios(
      completo: DiccionarioCompacto(
        codificarDiccionario(['casa', 'apple'], version: version),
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

/// Palabras con cuatro letras viables (a, c, e, n), así que las opciones de
/// JR-02 son siempre esas cuatro: `caña` y otras de 4 letras como `cbaa`, con
/// inicial, consonante, a y final.
final _palabras = [
  'caña',
  for (final inicial in 'acen'.split(''))
    for (final media in 'bdfghjklm'.split(''))
      for (final ultima in 'acen'.split('')) '$inicial${media}a$ultima',
];

DiccionarioCompacto diccionarioDePartida() =>
    DiccionarioCompacto(codificarDiccionario(_palabras, version: 1));

/// Un bot que juega con [diccionarioDePartida], siempre igual con la misma
/// [semilla]. [fallo] es la probabilidad de que se le acabe el tiempo.
Bot botDePrueba({double fallo = 0, int semilla = 1}) => Bot(
  comunes: ListaComun(
    codificarListaComun({for (final p in _palabras) p: 1}, version: 1),
  ),
  diccionario: diccionarioDePartida(),
  configuracion: ConfiguracionBot(
    etapas: [EtapaBot(fallo: fallo, rango: 1, candidatas: 1)],
  ),
  azar: Random(semilla),
);

/// Las 256 palabras de 4 letras con a, c, e y n: 16 con cada inicio de 2 letras.
final palabrasDeVariasLetras = [
  for (final a in 'acen'.split(''))
    for (final b in 'acen'.split(''))
      for (final c in 'acen'.split(''))
        for (final d in 'acen'.split('')) '$a$b$c$d',
];
