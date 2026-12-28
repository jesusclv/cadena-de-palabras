/// Simula partidas contra el bot con el diccionario real y resume cada nivel
/// (JR-16). Sirve para recalibrar sus tasas de fallo (RF-34). Desde
/// `tools/diccionario`:
///
///     dart run bin/simular_bot.dart [partidas por nivel]
library;

import 'dart:io';

import 'package:motor/motor.dart';
import 'package:preparar_diccionario/simulacion_bot.dart';

void main(List<String> argumentos) {
  final partidas = argumentos.isEmpty ? 2000 : int.parse(argumentos.first);
  const carpeta = '../../assets/diccionario';
  final comunes =
      ListaComun(File('$carpeta/comunes.bin').readAsBytesSync());
  final diccionario =
      DiccionarioCompacto(File('$carpeta/diccionario.bin').readAsBytesSync());
  for (final nivel in NivelBot.values) {
    final r = simularBot(
        nivel: nivel,
        comunes: comunes,
        diccionario: diccionario,
        partidas: partidas);
    print('${nivel.name}: pierde sus 3 vidas en ${r.derrotasPorVidas} de '
        '${r.partidas} (${(100 * r.tasaDeDerrotas).toStringAsFixed(1)} %); '
        'falla ${r.fallos} de ${r.turnos} turnos; '
        '${r.puntosPromedio.round()} puntos en promedio y '
        '${r.puntosPromedioEnCompletas.round()} en las partidas completas; '
        'deja una letra con ${r.promedioTrasPalabra.round()} palabras sin usar '
        'y, al elegir, con ${r.promedioAlElegir.round()}');
  }
}
