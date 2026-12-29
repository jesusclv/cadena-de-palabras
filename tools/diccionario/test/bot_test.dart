import 'dart:io';

import 'package:motor/motor.dart';
import 'package:preparar_diccionario/simulacion_bot.dart';
import 'package:test/test.dart';

/// JR-16 y RF-14 con el diccionario real. La simulación lanza un error si el
/// bot juega algo que la partida no acepta o fuera de tiempo.
void main() {
  final comunes = ListaComun(
      File('../../assets/diccionario/comunes.bin').readAsBytesSync());
  final diccionario = DiccionarioCompacto(
      File('../../assets/diccionario/diccionario.bin').readAsBytesSync());
  final resumenes = {
    for (final persona in Persona.values)
      persona: simularBot(
          comunes: comunes,
          diccionario: diccionario,
          partidas: 1000,
          persona: persona),
  };

  test('un jugador promedio gana cerca de la mitad (JR-16)', () {
    // Con 1,000 partidas, el azar mueve la tasa unos 1.6 puntos porcentuales.
    expect(resumenes[Persona.promedio]!.tasaDeLaPersona, closeTo(0.5, 0.07));
    final [novata, promedio, experta] = [
      for (final r in resumenes.values) r.tasaDeLaPersona,
    ];
    expect(novata, lessThan(promedio));
    expect(promedio, lessThan(experta));
  });

  test('las partidas duran pocos minutos (JR-14)', () {
    for (final MapEntry(key: persona, value: r) in resumenes.entries) {
      expect(r.minutosMediana, inInclusiveRange(2, 6), reason: persona.name);
      expect(r.minutos.last, lessThan(15), reason: persona.name);
    }
  });

  test('el bot falla menos en cada etapa, con el diccionario real (JR-16)', () {
    final etapas = resumenes[Persona.experta]!.etapas;
    for (var i = 1; i < etapas.length; i++) {
      expect(etapas[i].turnos, greaterThan(500), reason: 'etapa ${i + 1}');
      expect(etapas[i].tasaDeFallo, lessThan(etapas[i - 1].tasaDeFallo),
          reason: 'etapa ${i + 1}');
    }
  });

  test('se piden las letras de cada etapa, o menos (JR-07)', () {
    final etapas = resumenes[Persona.experta]!.etapas;
    expect(etapas[0].porLetras.keys, [1]);
    expect(etapas[1].porLetras.keys, unorderedEquals([1, 2]));
    expect(etapas[2].porLetras.keys, unorderedEquals([1, 2]));
    expect(etapas[3].porLetras.keys, unorderedEquals([1, 2, 3]));
  });

  test('solo pide 2 o 3 letras que el bot pueda responder (JR-07)', () {
    for (final MapEntry(key: persona, value: r) in resumenes.entries) {
      for (final etapa in r.etapas) {
        expect(etapa.sinPalabras, 0, reason: persona.name);
      }
    }
    // «ia» tiene 24 palabras en el diccionario y ninguna común.
    expect(diccionario.contarPorInicio('ia'), greaterThan(15));
    expect(comunes.contarPorInicio('ia'), 0);
  });

  test('sin palabras comunes para el inicio, no responde (JR-16)', () {
    final sinX = ListaComun(codificarListaComun({
      for (final palabra in comunes.palabras)
        if (!palabra.startsWith('x')) palabra: comunes.rangoDe(palabra)!,
    }, version: 1));
    final bot = Bot(comunes: sinX, diccionario: diccionario);
    var ms = 1800000000000;
    Partida partida;
    do {
      partida = Partida.iniciar(
          diccionario: diccionario,
          comunes: sinX,
          primerTurno: Jugador.b,
          ahoraMs: ms++);
    } while (!partida.opciones.contains('x'));
    partida = (partida.elegirLetra('x', ahoraMs: ms) as AccionAceptada).partida;
    expect(bot.decidir(partida, yo: Jugador.b), isA<BotSinRespuesta>());
  });
}
