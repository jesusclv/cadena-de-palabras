/// Resume las descargas de Google Books Ngram en un solo archivo (RF-38).
///
/// Solo hace falta si cambian esas descargas. Desde `tools/diccionario`:
///
///     dart run bin/ngram.dart
library;

import 'dart:io';
import 'dart:isolate';

import 'package:preparar_diccionario/fuentes.dart';
import 'package:preparar_diccionario/ngram.dart';

const String _descargas = 'fuentes';

/// Apariciones en minúsculas para entrar al resumen. Por debajo casi todo son
/// errores de escaneo.
const int _minimo = 20;

Future<void> main() async {
  final registro = RegistroDeFuentes.leer(File('fuentes.json'));
  final partes = await Future.wait([
    for (final fuente in registro.fuentes.where((f) => f.esNgram))
      Isolate.run(() async {
        final ruta = await verificar(fuente, _descargas);
        final conteos = <String, Conteo>{};
        await leerNgram(File(ruta).openRead().transform(gzip.decoder), conteos);
        return conteos;
      }),
  ]);
  final total = partes.first;
  for (final parte in partes.skip(1)) {
    for (final MapEntry(key: palabra, value: conteo) in parte.entries) {
      (total[palabra] ??= Conteo()).unir(conteo);
    }
  }
  final resumen =
      registro.fuentes.singleWhere((f) => f.id == 'frecuencia_espanol');
  final archivo = File('$_descargas/${resumen.ruta}');
  archivo.writeAsStringSync(escribirResumen(total, minimo: _minimo));
  print('${total.length} palabras leídas');
  print('${archivo.path}: ${await sumaDe(archivo.path)}');
}
