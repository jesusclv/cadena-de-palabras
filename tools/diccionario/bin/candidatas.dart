/// Escribe `candidatas.txt`: palabras frecuentes en Google Books Ngram que
/// faltan en el diccionario, para que las revise una persona (RF-38).
///
/// `bin/preparar.dart` no lee ese archivo: ninguna palabra de Ngram entra al
/// diccionario sin revisión. Desde `tools/diccionario`:
///
///     dart run bin/candidatas.dart [mínimo de apariciones]
library;

import 'dart:io';

import 'package:motor/motor.dart';
import 'package:preparar_diccionario/candidatas.dart';
import 'package:preparar_diccionario/fuentes.dart';
import 'package:preparar_diccionario/lectores.dart';
import 'package:preparar_diccionario/ngram.dart';
import 'package:preparar_diccionario/preparacion.dart';

const String _salida = 'candidatas.txt';

Future<void> main(List<String> argumentos) async {
  final salida = File(_salida);
  if (salida.existsSync()) {
    // Puede tener una revisión a medias.
    stderr.writeln('$_salida ya existe: bórralo o renómbralo para generar otro.');
    exitCode = 1;
    return;
  }
  final minimo = argumentos.isEmpty ? 10000 : int.parse(argumentos.first);
  final registro = RegistroDeFuentes.leer(File('fuentes.json'));
  final resumen = File(await verificar(
      registro.fuentes.singleWhere((f) => f.id == 'frecuencia_espanol'),
      'fuentes'));
  final diccionario = DiccionarioCompacto(
      File('../../assets/diccionario/diccionario.bin').readAsBytesSync());
  final candidatas = palabrasCandidatas(leerResumen(resumen.readAsStringSync()),
      diccionario: diccionario,
      excluidas: normalizarLista(
          leerLista(File('exclusiones/odio.txt').readAsStringSync())),
      minimo: minimo);
  final conPronombre = {
    ...candidatas
        .where((f) => llevaPronombre(f.palabra, diccionario.contiene)),
  };

  salida.writeAsStringSync([
    '# Candidatas con $minimo apariciones o más en Google Books Ngram',
    '# (2010 a 2019, CC BY 3.0), de la más frecuente a la menos.',
    for (final f in candidatas)
      if (!conPronombre.contains(f)) f.forma,
    '',
    '# Verbos con pronombres pegados',
    for (final f in conPronombre) '# ${f.forma}',
    '',
  ].join('\n'));
  print('${candidatas.length} candidatas en $_salida, '
      '${conPronombre.length} con pronombres pegados');
}
