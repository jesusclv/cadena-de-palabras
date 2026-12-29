/// Partidas simuladas contra el bot, para calibrar sus niveles (JR-16, RF-34).
library;

import 'dart:math';

import 'package:motor/motor.dart';

/// Un jugador simulado. Falla los turnos con las mismas reglas que el bot: la
/// probabilidad crece en línea recta conforme el turno se acorta (JR-09). Son
/// supuestos, no datos de jugadores reales.
enum Persona {
  novata(0.10, 0.30),
  promedio(0.05, 0.15),
  experta(0.02, 0.06),
  nuncaFalla(0, 0);

  final double falloConTurnoLargo;
  final double falloConTurnoCorto;

  const Persona(this.falloConTurnoLargo, this.falloConTurnoCorto);

  double probabilidadDeFallo(Duration turno) => ConfiguracionBot(
          falloConTurnoLargo: falloConTurnoLargo,
          falloConTurnoCorto: falloConTurnoCorto)
      .probabilidadDeFallo(turno, ConfiguracionPartida.contraBot);
}

/// Lo que pasó en varias partidas de un nivel.
final class ResumenBot {
  int partidas = 0;

  /// Partidas que ganó la persona.
  int ganadas = 0;

  /// Veces que al bot no le quedaban palabras comunes para la letra.
  int sinPalabras = 0;

  /// Palabras y minutos de cada partida, de menor a mayor.
  final List<int> palabras = [];
  final List<double> minutos = [];

  /// Palabras sin usar de la letra que dejó al rival con cada palabra.
  int sinUsarTrasPalabra = 0;
  int letrasTrasPalabra = 0;

  /// Lo mismo cuando eligió entre las 4 letras (JR-02).
  int sinUsarAlElegir = 0;
  int letrasElegidas = 0;

  double get tasaDeLaPersona => ganadas / partidas;
  double get sinPalabrasPorPartida => sinPalabras / partidas;
  int get palabrasMediana => palabras[partidas ~/ 2];
  double get minutosMediana => minutos[partidas ~/ 2];
  double get promedioTrasPalabra => sinUsarTrasPalabra / letrasTrasPalabra;
  double get promedioAlElegir => sinUsarAlElegir / letrasElegidas;
}

/// Las palabras de [diccionario] que terminan en cada letra, por inicial: con
/// ellas una persona intenta dejarle siempre la misma letra al bot.
Map<String, Map<String, List<String>>> palabrasPorFinal(
    DiccionarioCompacto diccionario) {
  final porFinal = {
    for (final ultima in alfabeto)
      ultima: {for (final inicial in alfabeto) inicial: <String>[]},
  };
  for (final palabra in diccionario.palabras) {
    porFinal[palabra[palabra.length - 1]]![palabra[0]]!.add(palabra);
  }
  return porFinal;
}

/// Juega [partidas] contra [persona], que tarda entre 2.5 s y el 75 % de su
/// tiempo y juega al azar palabras de los rangos 1 y 2. [semilla] las hace
/// repetibles.
///
/// Con [truco], las palabras de una letra en [palabrasPorFinal], la persona
/// siempre le deja esa letra al bot si puede. Conoce el diccionario completo,
/// así que es el peor caso. [letraDelTruco] es la que elige cuando se la ofrecen.
///
/// Lanza [StateError] si el bot hace algo que la partida no acepta.
ResumenBot simularBot({
  required NivelBot nivel,
  required ListaComun comunes,
  required DiccionarioCompacto diccionario,
  required int partidas,
  Persona persona = Persona.promedio,
  ConfiguracionBot? configuracion,
  Map<String, List<String>>? truco,
  String? letraDelTruco,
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
  final todas = {
    for (final letra in alfabeto)
      letra: [
        for (var rango = 1; rango <= rangosDeFrecuencia; rango++)
          ...comunes.palabrasCon(letra, rango: rango),
      ],
  };
  final deLaPersona = {
    for (final letra in alfabeto)
      letra: [
        for (final rango in [1, 2]) ...comunes.palabrasCon(letra, rango: rango),
      ],
  };

  String? alAzar(List<String> lista, Set<String> usadas) {
    for (var intento = 0; intento < 20 && lista.isNotEmpty; intento++) {
      final palabra = lista[azar.nextInt(lista.length)];
      if (!usadas.contains(palabra)) return palabra;
    }
    final libres = [
      for (final palabra in lista)
        if (!usadas.contains(palabra)) palabra,
    ];
    return libres.isEmpty ? null : libres[azar.nextInt(libres.length)];
  }

  DecisionBot decidirPersona(Partida partida, Set<String> usadas) {
    if (partida.estado == EstadoPartida.eligiendoLetra) {
      final opciones = partida.opciones;
      return BotEligeLetra(
          opciones.contains(letraDelTruco)
              ? letraDelTruco!
              : opciones[azar.nextInt(opciones.length)],
          espera: Duration(milliseconds: 1500 + azar.nextInt(3000)));
    }
    final ms = partida.deadlineMs! - partida.ultimaEscrituraMs;
    if (azar.nextDouble() <
        persona.probabilidadDeFallo(Duration(milliseconds: ms))) {
      return const BotSinRespuesta();
    }
    final letra = partida.letraObjetivo!;
    final palabra = (truco == null ? null : alAzar(truco[letra]!, usadas)) ??
        alAzar(deLaPersona[letra]!, usadas) ??
        alAzar(todas[letra]!, usadas);
    return palabra == null
        ? const BotSinRespuesta()
        : BotJuega(palabra,
            espera: Duration(
                milliseconds: 2500 + azar.nextInt(ms * 3 ~/ 4 - 2500)));
  }

  final resumen = ResumenBot();
  for (var numero = 0; numero < partidas; numero++) {
    final empieza = 1800000000000 + azar.nextInt(1 << 31);
    var partida = Partida.iniciar(
      diccionario: diccionario,
      primerTurno: Jugador.values[numero % 2],
      ahoraMs: empieza,
      configuracion: ConfiguracionPartida.contraBot,
    );
    while (partida.estado != EstadoPartida.terminada) {
      final eligiendo = partida.estado == EstadoPartida.eligiendoLetra;
      final leTocaAlBot =
          (eligiendo ? partida.eligeLetra : partida.turnoDe) == yo;
      final usadas = {for (final jugada in partida.palabras) jugada.palabra};
      final decision = leTocaAlBot
          ? bot.decidir(partida, yo: yo)
          : decidirPersona(partida, usadas);
      final inicio = partida.ultimaEscrituraMs;
      switch (decision) {
        case BotSinRespuesta():
          if (leTocaAlBot &&
              todas[partida.letraObjetivo]!.every(usadas.contains)) {
            resumen.sinPalabras++;
          }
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
    if (partida.desenlace!.ganador == yo.rival) resumen.ganadas++;
    resumen.palabras.add(partida.palabras.length);
    resumen.minutos.add((partida.ultimaEscrituraMs - empieza) / 60000);
  }
  resumen.palabras.sort();
  resumen.minutos.sort();
  return resumen;
}

Partida _aceptada(ResultadoAccion resultado) => switch (resultado) {
      AccionAceptada(:final partida) => partida,
      JugadaRechazada(:final motivo) =>
        throw StateError('Jugada rechazada: ${motivo.name}'),
      AccionFueraDeTiempo() => throw StateError('Acción fuera de tiempo'),
    };
