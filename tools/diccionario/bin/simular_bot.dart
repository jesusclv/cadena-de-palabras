/// Simula partidas contra el bot con el diccionario real (JR-16). Sirve para
/// recalibrar sus tasas de fallo (RF-34) y para comprobar que nadie le gana por
/// dejarle siempre una letra con pocas palabras comunes. Desde
/// `tools/diccionario`:
///
///     dart run bin/simular_bot.dart [partidas por fila]
///     dart run bin/simular_bot.dart truco [partidas por fila]
library;

import 'dart:io';
import 'dart:isolate';

import 'package:motor/motor.dart';
import 'package:preparar_diccionario/simulacion_bot.dart';

const String _carpeta = '../../assets/diccionario';

ListaComun _leerComunes() =>
    ListaComun(File('$_carpeta/comunes.bin').readAsBytesSync());
DiccionarioCompacto _leerDiccionario() =>
    DiccionarioCompacto(File('$_carpeta/diccionario.bin').readAsBytesSync());

Future<void> main(List<String> argumentos) async {
  final truco = argumentos.contains('truco');
  final numeros = argumentos.map(int.tryParse).nonNulls;
  final partidas = numeros.isEmpty ? 1000 : numeros.first;
  await (truco ? _probarTruco(partidas) : _calibrar(partidas));
}

/// Cada nivel contra cada tipo de persona.
Future<void> _calibrar(int partidas) async {
  print('persona\tnivel\tgana la persona\tpalabras\tminutos\t(mediana)');
  final filas = await Future.wait([
    for (final persona in Persona.values)
      Isolate.run(() {
        final comunes = _leerComunes();
        final diccionario = _leerDiccionario();
        return [
          for (final nivel in NivelBot.values)
            _fila(
                persona,
                nivel,
                simularBot(
                    nivel: nivel,
                    comunes: comunes,
                    diccionario: diccionario,
                    partidas: partidas,
                    persona: persona)),
        ].join('\n');
      }),
  ]);
  filas.forEach(print);
}

String _fila(Persona persona, NivelBot nivel, ResumenBot r) => [
      persona.name,
      nivel.name,
      '${(100 * r.tasaDeLaPersona).round()} %',
      r.palabrasMediana,
      '${r.minutosMediana.toStringAsFixed(1)} (máx. ${r.minutos.last.round()})',
    ].join('\t');

/// Cuánto le ayuda a una persona promedio dejarle siempre la misma letra al
/// bot, con cada letra. Entre paréntesis, las veces por partida que el bot se
/// queda sin palabras comunes.
Future<void> _probarTruco(int partidas) async {
  print('letra\tcomunes\t${NivelBot.values.map((n) => n.name).join('\t')}');
  const procesos = 4;
  final letras = [null, ...alfabeto];
  final partes = await Future.wait([
    for (var proceso = 0; proceso < procesos; proceso++)
      Isolate.run(() {
        final comunes = _leerComunes();
        final diccionario = _leerDiccionario();
        final porFinal = palabrasPorFinal(diccionario);
        return {
          for (var i = proceso; i < letras.length; i += procesos)
            i: [
              letras[i] ?? 'ninguna',
              if (letras[i] case final letra?)
                [
                  for (var rango = 1; rango <= rangosDeFrecuencia; rango++)
                    ...comunes.palabrasCon(letra, rango: rango),
                ].length
              else
                '',
              for (final nivel in NivelBot.values)
                switch (simularBot(
                    nivel: nivel,
                    comunes: comunes,
                    diccionario: diccionario,
                    partidas: partidas,
                    truco: porFinal[letras[i]],
                    letraDelTruco: letras[i])) {
                  final r => '${(100 * r.tasaDeLaPersona).round()} % '
                      '(${r.sinPalabrasPorPartida.toStringAsFixed(2)})',
                },
            ].join('\t'),
        };
      }),
  ]);
  final filas = {for (final parte in partes) ...parte};
  for (var i = 0; i < letras.length; i++) {
    print(filas[i]);
  }
}
