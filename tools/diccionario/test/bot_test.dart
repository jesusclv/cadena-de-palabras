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
    for (final nivel in NivelBot.values)
      nivel: simularBot(
          nivel: nivel,
          comunes: comunes,
          diccionario: diccionario,
          partidas: 400),
  };

  test('un jugador promedio le gana tan seguido como se decidió (JR-16)', () {
    const objetivo = {
      NivelBot.facil: 0.75,
      NivelBot.medio: 0.50,
      NivelBot.dificil: 0.25,
    };
    // Con 400 partidas, el azar mueve la tasa unos 2.5 puntos porcentuales.
    objetivo.forEach((nivel, tasa) => expect(
        resumenes[nivel]!.tasaDeLaPersona, closeTo(tasa, 0.08),
        reason: nivel.name));
  });

  test('sin límite de palabras, las partidas duran pocos minutos (JR-14)', () {
    for (final MapEntry(key: nivel, value: r) in resumenes.entries) {
      expect(r.minutosMediana, inInclusiveRange(4, 8), reason: nivel.name);
      expect(r.minutos.last, lessThan(20), reason: nivel.name);
    }
  });

  test('el difícil deja letras con muchas menos palabras que el fácil', () {
    final [facil, medio, dificil] = resumenes.values.toList();
    expect(dificil.promedioTrasPalabra, lessThan(medio.promedioTrasPalabra / 2));
    expect(medio.promedioTrasPalabra, lessThan(facil.promedioTrasPalabra));
    expect(dificil.promedioAlElegir, lessThan(medio.promedioAlElegir));
    expect(medio.promedioAlElegir, lessThan(facil.promedioAlElegir));
  });

  test('dejarle siempre una letra escasa no da ventaja (JR-16)', () {
    // Las que tienen menos palabras comunes. `bin/simular_bot.dart truco`
    // prueba las 27.
    final porFinal = palabrasPorFinal(diccionario);
    for (final letra in ['x', 'y', 'z', 'k']) {
      final r = simularBot(
          nivel: NivelBot.dificil,
          comunes: comunes,
          diccionario: diccionario,
          partidas: 200,
          truco: porFinal[letra],
          letraDelTruco: letra);
      expect(r.sinPalabrasPorPartida, lessThan(0.05), reason: letra);
      expect(r.tasaDeLaPersona,
          closeTo(resumenes[NivelBot.dificil]!.tasaDeLaPersona, 0.12),
          reason: letra);
    }
  });

  test('sin palabras comunes para la letra, no responde (JR-16)', () {
    final sinX = ListaComun(codificarListaComun({
      for (final palabra in comunes.palabras)
        if (!palabra.startsWith('x')) palabra: comunes.rangoDe(palabra)!,
    }, version: 1));
    for (final nivel in NivelBot.values) {
      final bot = Bot(nivel: nivel, comunes: sinX, diccionario: diccionario);
      var ms = 1800000000000;
      Partida partida;
      do {
        partida = Partida.iniciar(
            diccionario: diccionario,
            primerTurno: Jugador.b,
            ahoraMs: ms++,
            configuracion: ConfiguracionPartida.contraBot);
      } while (!partida.opciones.contains('x'));
      partida = (partida.elegirLetra('x', ahoraMs: ms) as AccionAceptada).partida;
      expect(bot.decidir(partida, yo: Jugador.b), isA<BotSinRespuesta>(),
          reason: nivel.name);
    }
  });
}
