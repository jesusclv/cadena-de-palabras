/// Partidas simuladas contra el bot, para calibrar sus niveles (JR-16, RF-34).
library;

import 'dart:math';

import 'package:motor/motor.dart';

/// Lo que pasó en varias partidas de un nivel.
final class ResumenBot {
  int partidas = 0;

  /// Partidas en las que el bot perdió sus 3 vidas.
  int derrotasPorVidas = 0;

  /// Turnos en los que se le acabó el tiempo.
  int fallos = 0;
  int turnos = 0;

  /// Puntos del bot, en todas las partidas y en las que llegaron al límite de
  /// palabras (JR-14).
  int puntos = 0;
  int puntosEnCompletas = 0;
  int partidasCompletas = 0;

  /// Palabras sin usar de la letra que dejó al rival con cada palabra.
  int sinUsarTrasPalabra = 0;
  int letrasTrasPalabra = 0;

  /// Lo mismo cuando eligió entre las 4 letras (JR-02).
  int sinUsarAlElegir = 0;
  int letrasElegidas = 0;

  double get tasaDeDerrotas => derrotasPorVidas / partidas;
  double get puntosPromedio => puntos / partidas;
  double get puntosPromedioEnCompletas => puntosEnCompletas / partidasCompletas;
  double get promedioTrasPalabra => sinUsarTrasPalabra / letrasTrasPalabra;
  double get promedioAlElegir => sinUsarAlElegir / letrasElegidas;
}

/// Juega [partidas] contra una persona simulada que nunca falla: juega al azar
/// palabras del rango 1 y elige las letras al azar. [semilla] las hace
/// repetibles.
///
/// Lanza [StateError] si el bot hace algo que la partida no acepta.
ResumenBot simularBot({
  required NivelBot nivel,
  required ListaComun comunes,
  required DiccionarioCompacto diccionario,
  required int partidas,
  ConfiguracionBot? configuracion,
  int semilla = 1,
}) {
  const yo = Jugador.b;
  final azar = Random(semilla);
  final bot = Bot(
      nivel: nivel,
      comunes: comunes,
      diccionario: diccionario,
      configuracion: configuracion,
      azar: azar);
  final deLaPersona = {
    for (final letra in alfabeto)
      letra: comunes.palabrasCon(letra, rango: 1).toList(),
  };
  String palabraDeLaPersona(String letra, Set<String> usadas) {
    final libres =
        deLaPersona[letra]!.where((p) => !usadas.contains(p)).toList();
    return libres.isEmpty
        ? diccionario.masFrecuente(letra, usadas)!
        : libres[azar.nextInt(libres.length)];
  }

  final resumen = ResumenBot();
  for (var numero = 0; numero < partidas; numero++) {
    var partida = Partida.iniciar(
      diccionario: diccionario,
      primerTurno: Jugador.values[numero % 2],
      ahoraMs: 1800000000000 + azar.nextInt(1 << 31),
      configuracion: ConfiguracionPartida.contraBot,
    );
    while (partida.estado != EstadoPartida.terminada) {
      final eligiendo = partida.estado == EstadoPartida.eligiendoLetra;
      final leTocaAlBot =
          (eligiendo ? partida.eligeLetra : partida.turnoDe) == yo;
      final usadas = {for (final jugada in partida.palabras) jugada.palabra};
      final DecisionBot decision;
      if (leTocaAlBot) {
        decision = bot.decidir(partida, yo: yo);
        if (!eligiendo) resumen.turnos++;
      } else {
        const espera = Duration(seconds: 3);
        decision = eligiendo
            ? BotEligeLetra(
                partida.opciones[azar.nextInt(partida.opciones.length)],
                espera: espera)
            : BotJuega(palabraDeLaPersona(partida.letraObjetivo!, usadas),
                espera: espera);
      }
      final inicio = partida.inicioTurnoMs ?? partida.ultimaEscrituraMs;
      switch (decision) {
        case BotSinRespuesta():
          resumen.fallos++;
          partida = partida.vencerTiempo(ahoraMs: partida.deadlineMs!);
        case BotEligeLetra(:final letra, :final espera):
          partida = _aceptada(partida.elegirLetra(letra,
              ahoraMs: inicio + espera.inMilliseconds));
          if (leTocaAlBot) {
            resumen.letrasElegidas++;
            resumen.sinUsarAlElegir +=
                palabrasSinUsar(letra, diccionario, usadas);
          }
        case BotJuega(:final palabra, :final espera):
          partida = _aceptada(partida.jugar(palabra,
              ahoraMs: inicio + espera.inMilliseconds));
          final letra = partida.letraObjetivo;
          if (leTocaAlBot && letra != null) {
            resumen.letrasTrasPalabra++;
            resumen.sinUsarTrasPalabra +=
                palabrasSinUsar(letra, diccionario, {...usadas, palabra});
          }
      }
    }
    resumen.partidas++;
    resumen.puntos += partida.puntos[yo]!;
    if (partida.vidas[yo] == 0) {
      resumen.derrotasPorVidas++;
    } else {
      resumen.partidasCompletas++;
      resumen.puntosEnCompletas += partida.puntos[yo]!;
    }
  }
  return resumen;
}

Partida _aceptada(ResultadoAccion resultado) => switch (resultado) {
      AccionAceptada(:final partida) => partida,
      JugadaRechazada(:final motivo) =>
        throw StateError('Jugada rechazada: ${motivo.name}'),
      AccionFueraDeTiempo() => throw StateError('Acción fuera de tiempo'),
    };
