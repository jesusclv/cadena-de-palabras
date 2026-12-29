/// Partidas simuladas contra el bot, para calibrar sus etapas (JR-16, RF-34).
library;

import 'dart:math';

import 'package:motor/motor.dart';

/// Un jugador simulado. Son supuestos, no datos de jugadores reales.
///
/// Falla más conforme el turno se acorta, en línea recta entre 20 y 8 s, y
/// conforme conoce menos palabras con el inicio que se pide.
enum Persona {
  novata(0.10, 0.30),
  promedio(0.05, 0.15),
  experta(0.02, 0.06);

  final double falloEn20s;
  final double falloEn8s;

  const Persona(this.falloEn20s, this.falloEn8s);

  /// Con una sola palabra conocida falla la mitad de las veces; con 10, el 9 %.
  double probabilidadDeFallo(Duration turno, int conocidas) {
    final avance = ((20000 - turno.inMilliseconds) / 12000).clamp(0.0, 1.0);
    final porTiempo = falloEn20s + (falloEn8s - falloEn20s) * avance;
    return porTiempo + (1 - porTiempo) / (1 + conocidas);
  }
}

/// Lo que pasó en una etapa.
final class ResumenEtapa {
  /// Turnos en que el bot tuvo que responder.
  int turnos = 0;

  /// Los que perdió por cualquier motivo.
  int fallos = 0;

  /// Los que perdió porque a la lista común no le quedaban palabras con ese
  /// inicio.
  int sinPalabras = 0;

  /// Turnos de los dos jugadores según cuántas letras se pidieron.
  final Map<int, int> porLetras = {};

  /// Turnos de la persona, y palabras comunes sin usar que tenía en total.
  int turnosDeLaPersona = 0;
  int comunesParaLaPersona = 0;

  double get tasaDeFallo => fallos / turnos;
  double get tasaSinPalabras => sinPalabras / turnos;
  double get comunesPorTurno => comunesParaLaPersona / turnosDeLaPersona;
}

/// Lo que pasó en varias partidas.
final class ResumenBot {
  int partidas = 0;

  /// Partidas que ganó la persona.
  int ganadas = 0;

  /// Palabras y minutos de cada partida, de menor a mayor.
  final List<int> palabras = [];
  final List<double> minutos = [];

  final List<ResumenEtapa> etapas = [
    for (final _ in ConfiguracionPartida.contraBot.etapas) ResumenEtapa(),
  ];

  double get tasaDeLaPersona => ganadas / partidas;
  int get palabrasMediana => palabras[partidas ~/ 2];
  double get minutosMediana => minutos[partidas ~/ 2];
}

/// Las palabras de [diccionario] que empiezan con cada letra.
Map<String, List<String>> palabrasPorInicial(DiccionarioCompacto diccionario) {
  final porInicial = {for (final letra in alfabeto) letra: <String>[]};
  for (final palabra in diccionario.palabras) {
    porInicial[palabra[0]]!.add(palabra);
  }
  return porInicial;
}

/// Juega [partidas] contra [persona], que tarda entre 2.5 s y el 75 % de su
/// tiempo y juega al azar palabras comunes de los rangos 1 y 2; si no hay, del
/// 3. [semilla] las hace repetibles.
///
/// Con [truco], el resultado de [palabrasPorInicial], la persona conoce el
/// diccionario completo y busca siempre una palabra que deje al bot sin palabras
/// comunes. Es el peor caso: nadie juega así de bien.
///
/// Lanza [StateError] si el bot hace algo que la partida no acepta.
ResumenBot simularBot({
  required ListaComun comunes,
  required DiccionarioCompacto diccionario,
  required int partidas,
  Persona persona = Persona.promedio,
  ConfiguracionBot configuracion = const ConfiguracionBot(),
  Map<String, List<String>>? truco,
  int semilla = 1,
}) {
  const yo = Jugador.b;
  const reglas = ConfiguracionPartida.contraBot;
  final azar = Random(semilla);
  final bot = Bot(
      comunes: comunes,
      diccionario: diccionario,
      configuracion: configuracion,
      azar: azar);

  final guardadas = <(String, int), List<String>>{};
  List<String> libres(String inicio, int rango, Set<String> usadas) => [
        for (final palabra in guardadas[(inicio, rango)] ??=
            comunes.palabrasCon(inicio, rango: rango).toList())
          if (!usadas.contains(palabra)) palabra,
      ];
  int comunesLibres(String inicio, Set<String> usadas) => [
        for (var rango = 1; rango <= rangosDeFrecuencia; rango++)
          libres(inicio, rango, usadas).length,
      ].reduce((a, b) => a + b);

  /// De 300 palabras al azar, la que deja al bot con menos palabras comunes.
  String? conTruco(Partida partida, Set<String> usadas) {
    final inicio = partida.inicioObjetivo!;
    final posibles = [
      for (final palabra in truco![inicio[0]]!)
        if (palabra.startsWith(inicio) && !usadas.contains(palabra)) palabra,
    ];
    String? mejor;
    var menos = 1 << 30;
    for (var i = 0; i < 300 && posibles.isNotEmpty && menos > 0; i++) {
      final palabra = posibles[azar.nextInt(posibles.length)];
      final siguiente = siguienteInicio(
        palabra: palabra,
        letras: reglas.etapa(partida.palabras.length + 1).letras,
        diccionario: diccionario,
        comunes: comunes,
        usadas: usadas,
        semilla: Semilla(
            ultimaEscrituraMs: partida.ultimaEscrituraMs, seq: partida.seq),
        minimoConVarias: reglas.minimoConVariasLetras,
        umbral: reglas.umbralViable,
      );
      if (siguiente == null) continue;
      final quedan = comunesLibres(siguiente, usadas);
      if (quedan < menos) (mejor, menos) = (palabra, quedan);
    }
    return mejor;
  }

  DecisionBot decidirPersona(Partida partida, Set<String> usadas) {
    if (partida.estado == EstadoPartida.eligiendoLetra) {
      final opciones = partida.opciones;
      return BotEligeLetra(opciones[azar.nextInt(opciones.length)],
          espera: Duration(milliseconds: 1500 + azar.nextInt(3000)));
    }
    final inicio = partida.inicioObjetivo!;
    final conocidas = [
      ...libres(inicio, 1, usadas),
      ...libres(inicio, 2, usadas),
    ];
    if (conocidas.isEmpty) conocidas.addAll(libres(inicio, 3, usadas));
    final ms = partida.deadlineMs! - partida.ultimaEscrituraMs;
    final fallo = persona.probabilidadDeFallo(
        Duration(milliseconds: ms), truco == null ? conocidas.length : 1 << 30);
    if (azar.nextDouble() < fallo) return const BotSinRespuesta();
    final palabra = truco != null
        ? conTruco(partida, usadas)
        : conocidas[azar.nextInt(conocidas.length)];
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
      comunes: comunes,
      primerTurno: Jugador.values[numero % 2],
      ahoraMs: empieza,
    );
    while (partida.estado != EstadoPartida.terminada) {
      final eligiendo = partida.estado == EstadoPartida.eligiendoLetra;
      final leTocaAlBot =
          (eligiendo ? partida.eligeLetra : partida.turnoDe) == yo;
      final usadas = {for (final jugada in partida.palabras) jugada.palabra};
      final decision = leTocaAlBot
          ? bot.decidir(partida, yo: yo)
          : decidirPersona(partida, usadas);
      if (!eligiendo) {
        final etapa =
            resumen.etapas[reglas.indiceDeEtapa(partida.palabras.length)];
        final inicio = partida.inicioObjetivo!;
        etapa.porLetras.update(inicio.length, (n) => n + 1, ifAbsent: () => 1);
        final quedan = comunesLibres(inicio, usadas);
        if (leTocaAlBot) {
          etapa.turnos++;
          if (decision is BotSinRespuesta) etapa.fallos++;
          if (quedan == 0) etapa.sinPalabras++;
        } else {
          etapa.turnosDeLaPersona++;
          etapa.comunesParaLaPersona += quedan;
        }
      }
      final inicio = partida.ultimaEscrituraMs;
      partida = switch (decision) {
        BotSinRespuesta() =>
          partida.vencerTiempo(ahoraMs: partida.deadlineMs!),
        BotEligeLetra(:final letra, :final espera) => _aceptada(partida
            .elegirLetra(letra, ahoraMs: inicio + espera.inMilliseconds)),
        BotJuega(:final palabra, :final espera) => _aceptada(
            partida.jugar(palabra, ahoraMs: inicio + espera.inMilliseconds)),
      };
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
