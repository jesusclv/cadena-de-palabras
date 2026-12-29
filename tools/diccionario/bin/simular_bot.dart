/// Simula partidas contra el bot con el diccionario real (JR-16). Sirve para
/// ajustar `packages/motor/lib/src/configuracion.dart`: muestra cuánto gana cada
/// tipo de persona y cómo le va al bot en cada etapa. Desde
/// `tools/diccionario`:
///
///     dart run bin/simular_bot.dart [partidas por fila]
library;

import 'dart:io';
import 'dart:isolate';

import 'package:motor/motor.dart';
import 'package:preparar_diccionario/simulacion_bot.dart';

const String _carpeta = '../../assets/diccionario';

Future<void> main(List<String> argumentos) async {
  final partidas = argumentos.map(int.tryParse).nonNulls.firstOrNull ?? 1000;
  final resumenes = await Future.wait([
    for (final (persona, truco) in [
      for (final persona in Persona.values) (persona, false),
      (Persona.promedio, true),
    ])
      Isolate.run(() {
        final diccionario = DiccionarioCompacto(
            File('$_carpeta/diccionario.bin').readAsBytesSync());
        return (
          truco ? 'truco' : persona.name,
          simularBot(
              comunes:
                  ListaComun(File('$_carpeta/comunes.bin').readAsBytesSync()),
              diccionario: diccionario,
              // Con el truco, cada partida tarda mucho más en simularse.
              partidas: truco ? partidas ~/ 10 : partidas,
              persona: persona,
              truco: truco ? palabrasPorInicial(diccionario) : null),
        );
      }),
  ]);

  print('persona\tgana la persona\tpalabras\tminutos\t(mediana)');
  for (final (nombre, r) in resumenes) {
    print('$nombre\t${_porcentaje(r.tasaDeLaPersona)}\t${r.palabrasMediana}\t'
        '${r.minutosMediana.toStringAsFixed(1)} '
        '(máx. ${r.minutos.last.round()})');
  }
  print('\npersona\tetapa\tfalla el bot\tsin palabras comunes\t'
      'letras pedidas (1, 2, 3)\tcomunes por turno de la persona');
  for (final (nombre, r) in resumenes) {
    for (final (i, e) in r.etapas.indexed) {
      if (e.turnos == 0 || e.turnosDeLaPersona == 0) continue;
      final turnos = e.turnos + e.turnosDeLaPersona;
      print([
        nombre,
        '${i + 1}',
        _porcentaje(e.tasaDeFallo),
        _porcentaje(e.tasaSinPalabras),
        [
          for (var n = 1; n <= 3; n++) _porcentaje((e.porLetras[n] ?? 0) / turnos),
        ].join(' '),
        e.comunesPorTurno.round(),
      ].join('\t'));
    }
  }
}

String _porcentaje(double parte) => '${(100 * parte).toStringAsFixed(1)} %';
