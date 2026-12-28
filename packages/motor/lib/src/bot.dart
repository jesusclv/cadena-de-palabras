/// El bot (JR-16, RF-14): qué juega, qué letra elige y cuánto tarda.
///
/// Solo decide. Como el resto del motor, no lee el reloj: devuelve cuánto debe
/// esperar la app antes de aplicar la decisión a la [Partida].
library;

import 'dart:math';

import 'diccionario_compacto.dart';
import 'jr18.dart';
import 'partida.dart';
import 'siguiente_letra.dart';

/// Los tres niveles del bot (RF-14).
enum NivelBot {
  facil(rango: 1),
  medio(rango: 2),
  dificil(rango: 3);

  /// Su rango de frecuencia en la lista común (JR-16).
  final int rango;

  const NivelBot({required this.rango});
}

/// Valores del bot que el administrador podrá cambiar con Remote Config
/// (RF-34).
final class ConfiguracionBot {
  /// Probabilidad, de 0 a 1, de que se le acabe el tiempo en un turno que dura
  /// [ConfiguracionPartida.tiempoInicial].
  final double falloConTurnoLargo;

  /// La misma probabilidad en un turno que dura
  /// [ConfiguracionPartida.tiempoMinimo]. Entre los dos crece en línea recta
  /// conforme el turno se acorta (JR-09).
  final double falloConTurnoCorto;

  /// Lo menos que tarda en jugar o en elegir letra.
  final Duration esperaMinima;

  /// Lo más que tarda, como parte de su tiempo: de 0 a 1.
  final double esperaMaxima;

  const ConfiguracionBot({
    required this.falloConTurnoLargo,
    required this.falloConTurnoCorto,
    this.esperaMinima = const Duration(seconds: 2),
    this.esperaMaxima = 0.6,
  })  : assert(falloConTurnoLargo >= 0 && falloConTurnoLargo <= 1),
        assert(falloConTurnoCorto >= 0 && falloConTurnoCorto <= 1),
        assert(esperaMaxima > 0 && esperaMaxima < 1);

  /// Valores iniciales de [nivel]. Calibrados para que, en una partida de 60
  /// palabras contra alguien que nunca falla, el bot pierda sus 3 vidas cerca
  /// del 59 % de las veces en fácil, 19 % en medio y 2 % en difícil. Se pueden
  /// comprobar con `tools/diccionario/bin/simular_bot.dart`.
  factory ConfiguracionBot.predeterminada(NivelBot nivel) => switch (nivel) {
        NivelBot.facil => const ConfiguracionBot(
            falloConTurnoLargo: 0.05, falloConTurnoCorto: 0.15),
        NivelBot.medio => const ConfiguracionBot(
            falloConTurnoLargo: 0.025, falloConTurnoCorto: 0.075),
        NivelBot.dificil => const ConfiguracionBot(
            falloConTurnoLargo: 0.01, falloConTurnoCorto: 0.03),
      };

  /// Probabilidad de fallar un turno que dura [turno], con los límites de
  /// [partida].
  double probabilidadDeFallo(Duration turno, ConfiguracionPartida partida) {
    final largo = partida.tiempoInicial.inMilliseconds;
    final corto = partida.tiempoMinimo.inMilliseconds;
    if (largo <= corto) return falloConTurnoLargo;
    final avance =
        ((largo - turno.inMilliseconds) / (largo - corto)).clamp(0.0, 1.0);
    return falloConTurnoLargo +
        (falloConTurnoCorto - falloConTurnoLargo) * avance;
  }
}

/// Lo que decide el bot.
sealed class DecisionBot {
  const DecisionBot();
}

/// Juega [palabra] cuando pasa [espera] desde que empezó su turno
/// ([Partida.ultimaEscrituraMs]).
final class BotJuega extends DecisionBot {
  final String palabra;
  final Duration espera;

  const BotJuega(this.palabra, {required this.espera});
}

/// Elige [letra] para el rival cuando pasa [espera] desde que se ofrecieron las
/// opciones (JR-02).
final class BotEligeLetra extends DecisionBot {
  final String letra;
  final Duration espera;

  const BotEligeLetra(this.letra, {required this.espera});
}

/// No responde: hay que esperar el límite y llamar a [Partida.vencerTiempo].
final class BotSinRespuesta extends DecisionBot {
  const BotSinRespuesta();
}

/// Un rival controlado por el teléfono. La app siempre debe identificarlo como
/// bot (JR-16).
final class Bot {
  /// Palabras entre las que escoge en cada turno.
  static const int _candidatas = 3;

  final NivelBot nivel;
  final ConfiguracionBot configuracion;
  final ListaComun _comunes;
  final DiccionarioCompacto _diccionario;
  final Random _azar;

  /// [azar] permite repetir una partida en las pruebas. Nada de lo que decide
  /// el bot tiene que coincidir con el servidor, así que no usa JR-18.
  Bot({
    required this.nivel,
    required ListaComun comunes,
    required DiccionarioCompacto diccionario,
    ConfiguracionBot? configuracion,
    Random? azar,
  })  : configuracion =
            configuracion ?? ConfiguracionBot.predeterminada(nivel),
        _comunes = comunes,
        _diccionario = diccionario,
        _azar = azar ?? Random();

  /// Qué hace el bot, que juega como [yo], en el estado actual de [partida].
  ///
  /// Se llama una sola vez por estado: cada llamada vuelve a sortear. Lanza
  /// [StateError] si no le toca actuar.
  DecisionBot decidir(Partida partida, {required Jugador yo}) {
    final leToca = switch (partida.estado) {
      EstadoPartida.eligiendoLetra => partida.eligeLetra == yo,
      EstadoPartida.jugando => partida.turnoDe == yo,
      EstadoPartida.terminada => false,
    };
    if (!leToca) throw StateError('Al bot no le toca actuar.');

    final usadas = {for (final jugada in partida.palabras) jugada.palabra};
    if (partida.estado == EstadoPartida.eligiendoLetra) {
      return BotEligeLetra(_elegirLetra(partida.opciones, usadas),
          espera: _espera(partida.configuracion.tiempoParaElegir));
    }

    final turno = Duration(
        milliseconds: partida.deadlineMs! - partida.ultimaEscrituraMs);
    final fallo =
        configuracion.probabilidadDeFallo(turno, partida.configuracion);
    if (_azar.nextDouble() < fallo) return const BotSinRespuesta();
    final palabra = _elegirPalabra(partida, usadas);
    return palabra == null
        ? const BotSinRespuesta()
        : BotJuega(palabra, espera: _espera(turno));
  }

  /// Entre [ConfiguracionBot.esperaMinima] y la parte máxima de [tiempo].
  Duration _espera(Duration tiempo) {
    final maxima =
        (tiempo.inMilliseconds * configuracion.esperaMaxima).floor();
    final minima = min(configuracion.esperaMinima.inMilliseconds, maxima);
    return Duration(
        milliseconds: minima + _azar.nextInt(maxima - minima + 1));
  }

  String _elegirLetra(List<String> opciones, Set<String> usadas) {
    int sinUsar(String letra) => palabrasSinUsar(letra, _diccionario, usadas);
    return switch (nivel) {
      NivelBot.facil => _mejor(opciones, sinUsar),
      NivelBot.medio => opciones[_azar.nextInt(opciones.length)],
      NivelBot.dificil => _mejor(opciones, (letra) => -sinUsar(letra)),
    };
  }

  /// `null` solo si no queda ninguna palabra permitida para la letra. No pasa
  /// con el diccionario real, donde cada letra tiene más de 60 (JR-14).
  String? _elegirPalabra(Partida partida, Set<String> usadas) {
    final candidatas = _sacarCandidatas(partida.letraObjetivo!, usadas);
    if (candidatas.isEmpty) return null;
    switch (nivel) {
      case NivelBot.facil:
        return _mejor(candidatas, (palabra) => -palabra.length);
      case NivelBot.medio:
        // Ya vienen en orden aleatorio.
        return candidatas.first;
      case NivelBot.dificil:
        final sinUsar = {
          for (final palabra in candidatas)
            palabra: _sinUsarParaElRival(palabra, partida, usadas),
        };
        final minimo = sinUsar.values.reduce(min);
        return _mejor([
          for (final palabra in candidatas)
            if (sinUsar[palabra] == minimo) palabra,
        ], (palabra) => palabra.length);
    }
  }

  /// Hasta [_candidatas] palabras sin usar, al azar y en orden aleatorio, del
  /// primer rango que tenga alguna: el suyo y después los otros, del más
  /// frecuente al menos. Si no queda ninguna, la más frecuente del diccionario
  /// completo (JR-16).
  List<String> _sacarCandidatas(String letra, Set<String> usadas) {
    for (final rango in [
      nivel.rango,
      for (var r = 1; r <= rangosDeFrecuencia; r++)
        if (r != nivel.rango) r,
    ]) {
      final libres = [
        for (final palabra in _comunes.palabrasCon(letra, rango: rango))
          if (!usadas.contains(palabra)) palabra,
      ];
      if (libres.isEmpty) continue;
      return [
        for (var i = 0; i < _candidatas && libres.isNotEmpty; i++)
          libres.removeAt(_azar.nextInt(libres.length)),
      ];
    }
    final respaldo = _diccionario.masFrecuente(letra, usadas);
    return [if (respaldo != null) respaldo];
  }

  /// Cuántas palabras le quedan al rival si el bot juega [palabra], con la
  /// misma letra que calculará la partida (JR-06, JR-07). Es 0 si la partida
  /// termina con ella (JR-14).
  int _sinUsarParaElRival(
      String palabra, Partida partida, Set<String> usadas) {
    if (partida.palabras.length + 1 >=
        partida.configuracion.limiteDePalabras) {
      return 0;
    }
    final letra = siguienteLetra(
      palabra: palabra,
      diccionario: _diccionario,
      usadas: usadas,
      semilla: Semilla(
          ultimaEscrituraMs: partida.ultimaEscrituraMs, seq: partida.seq),
      umbral: partida.configuracion.umbralViable,
    );
    return letra == null
        ? 0
        : palabrasSinUsar(letra, _diccionario, {...usadas, palabra});
  }

  /// El elemento con más [valor]; si empatan, el primero.
  static String _mejor(List<String> elementos, int Function(String) valor) =>
      elementos.reduce((a, b) => valor(b) > valor(a) ? b : a);
}
