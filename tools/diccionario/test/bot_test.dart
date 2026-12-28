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

  test('pierde sus 3 vidas tan seguido como se decidió', () {
    const objetivo = {
      NivelBot.facil: 0.59,
      NivelBot.medio: 0.19,
      NivelBot.dificil: 0.02,
    };
    // Con 400 partidas, el azar mueve la tasa unos 2.5 puntos.
    objetivo.forEach((nivel, tasa) => expect(
        resumenes[nivel]!.tasaDeDerrotas, closeTo(tasa, 0.08),
        reason: nivel.name));
  });

  test('cada nivel suma más puntos que el anterior', () {
    final puntos = [
      for (final r in resumenes.values) r.puntosPromedioEnCompletas,
    ];
    expect(puntos[1], greaterThan(puntos[0]));
    expect(puntos[2], greaterThan(puntos[1]));
  });

  test('el difícil deja letras con muchas menos palabras', () {
    final dificil = resumenes[NivelBot.dificil]!;
    for (final nivel in [NivelBot.facil, NivelBot.medio]) {
      expect(dificil.promedioTrasPalabra,
          lessThan(resumenes[nivel]!.promedioTrasPalabra / 2));
      expect(dificil.promedioAlElegir,
          lessThan(resumenes[nivel]!.promedioAlElegir));
    }
  });

  test('responde en menos de 100 ms aunque el rango se agote', () {
    // Las letras sin palabras comunes (ñ, x) usan el diccionario completo.
    for (final nivel in NivelBot.values) {
      final bot =
          Bot(nivel: nivel, comunes: comunes, diccionario: diccionario);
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
      final reloj = Stopwatch()..start();
      bot.decidir(partida, yo: Jugador.b);
      expect(reloj.elapsedMilliseconds, lessThan(100), reason: nivel.name);
    }
  });
}
