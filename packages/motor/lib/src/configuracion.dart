/// Todos los valores de la dificultad progresiva (JR-02, JR-07, JR-09 a JR-12,
/// JR-16, RF-34), en un solo lugar: para ajustar el juego basta con cambiar este
/// archivo. El administrador podrá cambiarlos con Remote Config (RF-34).
///
/// `tools/diccionario/bin/simular_bot.dart` muestra el efecto de cada cambio.
library;

import 'dart:math';

/// Lo que se le pide a los dos jugadores desde cierta palabra (JR-09).
final class Etapa {
  /// Número de la primera palabra de la etapa. Cuenta las palabras aceptadas en
  /// toda la partida, de los dos jugadores.
  final int desde;

  /// Cuántas letras finales de la palabra anterior hay que usar, como máximo
  /// (JR-06, JR-07).
  final int letras;

  /// Tiempo por turno al empezar la etapa.
  final Duration tiempo;

  /// Cada cuántas palabras baja 1 s el tiempo, o `null` si no baja.
  final int? palabrasPorBaja;

  const Etapa({
    required this.desde,
    required this.letras,
    required this.tiempo,
    this.palabrasPorBaja,
  })  : assert(desde > 0),
        assert(letras > 0),
        assert(palabrasPorBaja == null || palabrasPorBaja > 0);
}

/// Cómo juega el bot en una etapa (JR-16).
final class EtapaBot {
  /// Probabilidad, de 0 a 1, de que se le acabe el tiempo.
  final double fallo;

  /// El rango de frecuencia que prefiere en la lista común: 1 tiene las palabras
  /// más conocidas.
  final int rango;

  /// Entre cuántas palabras al azar escoge la que le deja al rival el inicio con
  /// menos palabras sin usar. Con 1 no busca finales difíciles.
  final int candidatas;

  const EtapaBot({
    required this.fallo,
    required this.rango,
    required this.candidatas,
  })  : assert(fallo >= 0 && fallo <= 1),
        assert(candidatas > 0);

  bool get buscaFinalesDificiles => candidatas > 1;
}

/// Valores de la partida, iguales para los dos jugadores.
final class ConfiguracionPartida {
  /// De la primera a la última.
  final List<Etapa> etapas;

  /// El tiempo por turno nunca baja de este valor (JR-09).
  final Duration tiempoMinimo;

  /// Palabras comunes sin usar que debe tener un inicio de 2 letras o más para
  /// pedirlo. Si no llega, se pide una letra menos (JR-07).
  final int minimoConVariasLetras;

  /// Palabras sin usar del diccionario completo que necesita una letra para ser
  /// viable (JR-07).
  final int umbralViable;

  /// Tiempo para elegir letra (JR-02).
  final Duration tiempoParaElegir;

  /// Margen de JR-10 para absorber la latencia. En una partida local es cero.
  final Duration margen;

  final int vidasIniciales;

  /// Cuánto se ve el aviso al subir de etapa.
  final Duration duracionDelAviso;

  const ConfiguracionPartida({
    this.etapas = const [
      Etapa(desde: 1, letras: 1, tiempo: Duration(seconds: 15)),
      Etapa(desde: 11, letras: 2, tiempo: Duration(seconds: 15)),
      Etapa(desde: 21, letras: 2, tiempo: Duration(seconds: 12)),
      Etapa(
          desde: 31,
          letras: 3,
          tiempo: Duration(seconds: 12),
          palabrasPorBaja: 5),
    ],
    this.tiempoMinimo = const Duration(seconds: 8),
    this.minimoConVariasLetras = 15,
    this.umbralViable = 1,
    this.tiempoParaElegir = const Duration(seconds: 8),
    this.margen = Duration.zero,
    this.vidasIniciales = 3,
    this.duracionDelAviso = const Duration(seconds: 3),
  })  : assert(minimoConVariasLetras > 0),
        assert(umbralViable > 0),
        assert(vidasIniciales > 0);

  /// Una persona contra el bot (RF-14), sin servidor y por eso sin margen
  /// (JR-10).
  static const contraBot = ConfiguracionPartida();

  /// Posición en [etapas] de la etapa del turno que empieza cuando ya hay
  /// [aceptadas] palabras.
  int indiceDeEtapa(int aceptadas) =>
      max(0, etapas.lastIndexWhere((etapa) => etapa.desde <= aceptadas + 1));

  Etapa etapa(int aceptadas) => etapas[indiceDeEtapa(aceptadas)];

  /// Tiempo del turno que empieza cuando ya hay [aceptadas] palabras (JR-09).
  Duration tiempoDeTurno(int aceptadas) {
    final actual = etapa(aceptadas);
    final porBaja = actual.palabrasPorBaja;
    if (porBaja == null) return actual.tiempo;
    final bajas = (aceptadas + 1 - actual.desde) ~/ porBaja;
    final tiempo = actual.tiempo - Duration(seconds: bajas);
    return tiempo < tiempoMinimo ? tiempoMinimo : tiempo;
  }
}

/// Valores del bot.
final class ConfiguracionBot {
  /// Una por cada etapa de la partida, en el mismo orden. Si hay menos, la
  /// última vale para las que faltan.
  final List<EtapaBot> etapas;

  /// Lo menos que tarda en jugar o en elegir letra.
  final Duration esperaMinima;

  /// Lo más que tarda, como parte de su tiempo: de 0 a 1.
  final double esperaMaxima;

  const ConfiguracionBot({
    this.etapas = const [
      EtapaBot(fallo: 0.20, rango: 1, candidatas: 1),
      EtapaBot(fallo: 0.15, rango: 2, candidatas: 1),
      EtapaBot(fallo: 0.10, rango: 3, candidatas: 3),
      EtapaBot(fallo: 0.05, rango: 3, candidatas: 5),
    ],
    this.esperaMinima = const Duration(seconds: 2),
    this.esperaMaxima = 0.6,
  }) : assert(esperaMaxima > 0 && esperaMaxima < 1);

  EtapaBot etapa(int indice) => etapas[min(indice, etapas.length - 1)];
}
