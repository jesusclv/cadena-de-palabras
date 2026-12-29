/// El bot (JR-16, RF-14): qué juega, qué letra elige y cuánto tarda.
///
/// Solo decide. Como el resto del motor, no lee el reloj: devuelve cuánto debe
/// esperar la app antes de aplicar la decisión a la [Partida].
library;

import 'dart:math';

import 'configuracion.dart';
import 'diccionario_compacto.dart';
import 'jr18.dart';
import 'partida.dart';
import 'siguiente_letra.dart';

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

/// No responde, porque falló o porque no le quedan palabras comunes: hay que
/// esperar el límite y llamar a [Partida.vencerTiempo].
final class BotSinRespuesta extends DecisionBot {
  const BotSinRespuesta();
}

/// Un rival controlado por el teléfono. La app siempre debe identificarlo como
/// bot (JR-16).
final class Bot {
  final ConfiguracionBot configuracion;

  /// Las palabras que puede jugar. La partida debe usar la misma lista (JR-07).
  final ListaComun comunes;
  final DiccionarioCompacto _diccionario;
  final Random _azar;

  /// [azar] permite repetir una partida en las pruebas. Nada de lo que decide
  /// el bot tiene que coincidir con el servidor, así que no usa JR-18.
  Bot({
    required this.comunes,
    required DiccionarioCompacto diccionario,
    this.configuracion = const ConfiguracionBot(),
    Random? azar,
  })  : _diccionario = diccionario,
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
    final etapa = configuracion.etapa(
        partida.configuracion.indiceDeEtapa(partida.palabras.length));
    if (partida.estado == EstadoPartida.eligiendoLetra) {
      return BotEligeLetra(_elegirLetra(partida.opciones, usadas, etapa),
          espera: _espera(partida.configuracion.tiempoParaElegir));
    }

    final turno = Duration(
        milliseconds: partida.deadlineMs! - partida.ultimaEscrituraMs);
    if (_azar.nextDouble() < etapa.fallo) return const BotSinRespuesta();
    final palabra = _elegirPalabra(partida, usadas, etapa);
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

  /// La que tiene menos palabras sin usar, si ya busca finales difíciles. Antes,
  /// cualquiera.
  String _elegirLetra(
          List<String> opciones, Set<String> usadas, EtapaBot etapa) =>
      etapa.buscaFinalesDificiles
          ? _menor(opciones,
              (letra) => palabrasSinUsar(letra, _diccionario, usadas))
          : opciones[_azar.nextInt(opciones.length)];

  /// De las candidatas, la que le deja al rival el inicio con menos palabras sin
  /// usar. `null` si a la lista común no le quedan palabras con el inicio que se
  /// pide.
  String? _elegirPalabra(
      Partida partida, Set<String> usadas, EtapaBot etapa) {
    // Vienen en orden aleatorio, así que los empates se resuelven al azar.
    final candidatas =
        _sacarCandidatas(partida.inicioObjetivo!, usadas, etapa);
    if (candidatas.length < 2) return candidatas.firstOrNull;
    return _menor(candidatas,
        (palabra) => _sinUsarParaElRival(palabra, partida, usadas));
  }

  /// Hasta [EtapaBot.candidatas] palabras sin usar, al azar y en orden
  /// aleatorio, del primer rango que tenga alguna: el de la etapa y después los
  /// otros, del más frecuente al menos (JR-16). Solo usa la lista común, que
  /// está revisada.
  List<String> _sacarCandidatas(
      String inicio, Set<String> usadas, EtapaBot etapa) {
    for (final rango in [
      etapa.rango,
      for (var r = 1; r <= rangosDeFrecuencia; r++)
        if (r != etapa.rango) r,
    ]) {
      final libres = [
        for (final palabra in comunes.palabrasCon(inicio, rango: rango))
          if (!usadas.contains(palabra)) palabra,
      ];
      if (libres.isEmpty) continue;
      return [
        for (var i = 0; i < etapa.candidatas && libres.isNotEmpty; i++)
          libres.removeAt(_azar.nextInt(libres.length)),
      ];
    }
    return const [];
  }

  /// Cuántas palabras le quedan al rival si el bot juega [palabra], con la
  /// mismas letras que pedirá la partida (JR-06, JR-07). Es 0 si la partida
  /// termina con ella (JR-14).
  int _sinUsarParaElRival(
      String palabra, Partida partida, Set<String> usadas) {
    final configuracion = partida.configuracion;
    final inicio = siguienteInicio(
      palabra: palabra,
      letras: configuracion.etapa(partida.palabras.length + 1).letras,
      diccionario: _diccionario,
      comunes: comunes,
      usadas: usadas,
      semilla: Semilla(
          ultimaEscrituraMs: partida.ultimaEscrituraMs, seq: partida.seq),
      minimoConVarias: configuracion.minimoConVariasLetras,
      umbral: configuracion.umbralViable,
    );
    return inicio == null
        ? 0
        : palabrasSinUsar(inicio, _diccionario, {...usadas, palabra});
  }

  /// El elemento con menos [valor]; si empatan, el primero.
  static String _menor(List<String> elementos, int Function(String) valor) =>
      elementos.reduce((a, b) => valor(b) < valor(a) ? b : a);
}
