/// Partida entre dos jugadores: tiempo, vidas, puntos y final (JR-09 a JR-14).
///
/// Sigue la máquina de estados de la sección 3.4, desde la elección de letra.
/// El motor no lee el reloj: cada acción recibe la hora (`ahoraMs`), en
/// milisegundos desde 1970. En una partida local es la del teléfono. Para que
/// cambiar la hora del teléfono no altere los límites, conviene leerla una vez
/// al iniciar y sumarle después el tiempo de un `Stopwatch`.
library;

import 'diccionario.dart';
import 'jr18.dart';
import 'siguiente_letra.dart';
import 'validacion.dart';

/// Los dos jugadores de una partida (JR-01).
enum Jugador {
  a,
  b;

  Jugador get rival => this == a ? b : a;
}

/// Estados de la sección 3.4 que existen en una partida local.
enum EstadoPartida {
  /// `picking_letter`: [Partida.eligeLetra] escoge una de las opciones (JR-02).
  eligiendoLetra,

  /// `playing`: [Partida.turnoDe] debe responder (JR-10).
  jugando,

  /// `finished`: hay un [Partida.desenlace].
  terminada,
}

/// Por qué terminó la partida.
enum MotivoFin {
  /// Un jugador se quedó con 0 vidas (JR-12).
  sinVidas,

  /// Un jugador se rindió (JR-12, RF-10).
  rendicion,

  /// Se llegó al límite de palabras (JR-14).
  limiteDePalabras,

  /// No quedan letras viables (JR-07, JR-14).
  sinLetrasViables,
}

/// Cómo terminó la partida.
final class Desenlace {
  /// Quién ganó, o `null` si fue empate (JR-14).
  final Jugador? ganador;
  final MotivoFin motivo;

  const Desenlace({required this.ganador, required this.motivo});
}

/// Una palabra aceptada.
final class Jugada {
  final Jugador jugador;

  /// Ya normalizada (JR-03).
  final String palabra;

  /// Tantos como letras (JR-13).
  final int puntos;

  const Jugada({
    required this.jugador,
    required this.palabra,
    required this.puntos,
  });
}

/// Valores de la partida. Los predeterminados son los de la sección 3.3.
final class ConfiguracionPartida {
  /// Tiempo del primer turno (JR-09).
  final Duration tiempoInicial;

  /// El tiempo por turno nunca baja de este valor (JR-09).
  final Duration tiempoMinimo;

  /// Cada cuántas palabras aceptadas baja 1 s el tiempo por turno (JR-09).
  final int palabrasPorBaja;

  /// Tiempo para elegir letra (JR-02).
  final Duration tiempoParaElegir;

  /// Margen de JR-10 para absorber la latencia. En una partida local es cero.
  final Duration margen;

  /// Pausa antes de cada turno, para pasar el teléfono (RF-12): después de
  /// cada palabra aceptada y de cada elección de letra.
  final Duration transicion;

  final int vidasIniciales;
  final int limiteDePalabras;

  /// Palabras sin usar que necesita una letra para ser viable (JR-07).
  final int umbralViable;

  const ConfiguracionPartida({
    this.tiempoInicial = const Duration(seconds: 20),
    this.tiempoMinimo = const Duration(seconds: 8),
    this.palabrasPorBaja = 5,
    this.tiempoParaElegir = const Duration(seconds: 8),
    this.margen = Duration.zero,
    this.transicion = Duration.zero,
    this.vidasIniciales = 3,
    this.limiteDePalabras = 60,
    this.umbralViable = umbralViablePredeterminado,
  })  : assert(palabrasPorBaja > 0),
        assert(vidasIniciales > 0),
        assert(limiteDePalabras > 0),
        assert(umbralViable > 0);

  /// Dos personas en un mismo teléfono (RF-12).
  static const dosPersonas =
      ConfiguracionPartida(transicion: Duration(seconds: 3));

  /// Una persona contra el bot (RF-14): no hay teléfono que pasar.
  static const contraBot = ConfiguracionPartida();

  /// Tiempo del turno cuando ya hay [aceptadas] palabras entre los dos (JR-09).
  Duration tiempoDeTurno(int aceptadas) {
    final tiempo =
        tiempoInicial - Duration(seconds: aceptadas ~/ palabrasPorBaja);
    return tiempo < tiempoMinimo ? tiempoMinimo : tiempo;
  }
}

/// Resultado de [Partida.elegirLetra] y [Partida.jugar].
sealed class ResultadoAccion {
  const ResultadoAccion();
}

/// La acción vale: [partida] es el estado nuevo.
final class AccionAceptada extends ResultadoAccion {
  final Partida partida;

  const AccionAceptada(this.partida);
}

/// La palabra no vale. La partida sigue igual y el jugador puede reintentar
/// mientras le quede tiempo (JR-08).
final class JugadaRechazada extends ResultadoAccion {
  final MotivoRechazo motivo;

  const JugadaRechazada(this.motivo);
}

/// La acción llegó cuando el límite ya había vencido (JR-10). La partida sigue
/// igual hasta que se llame a [Partida.vencerTiempo].
final class AccionFueraDeTiempo extends ResultadoAccion {
  const AccionFueraDeTiempo();
}

/// El estado de una partida. Es inmutable: cada acción devuelve otro estado,
/// con [seq] + 1 (JR-17).
///
/// Las acciones lanzan [StateError] si el estado no las permite y
/// [ArgumentError] si la hora es anterior a [ultimaEscrituraMs].
final class Partida {
  final Diccionario _diccionario;
  final ConfiguracionPartida configuracion;
  final EstadoPartida estado;

  /// Contador de cambios de estado (JR-17).
  final int seq;

  /// Hora del último cambio de estado.
  final int ultimaEscrituraMs;

  /// Con la que se calcularon las últimas opciones o la última letra de
  /// respaldo: [ultimaEscrituraMs] y [seq] de antes de ese cambio (JR-02).
  final Semilla semilla;

  /// Quién debe responder, también mientras se elige la letra.
  final Jugador turnoDe;

  /// `null` si no hay un turno en curso.
  final String? letraObjetivo;

  /// Cuándo arranca el reloj del turno: después de la transición (RF-12).
  final int? inicioTurnoMs;

  /// Cuándo llega a cero el reloj del turno (JR-10).
  final int? deadlineMs;

  /// Letras entre las que escoge [eligeLetra]. Está vacía fuera de
  /// [EstadoPartida.eligiendoLetra].
  final List<String> opciones;

  /// Cuándo se agota el tiempo para elegir letra (JR-02).
  final int? pickDeadlineMs;

  final Map<Jugador, int> vidas;
  final Map<Jugador, int> puntos;

  /// Las palabras aceptadas, en orden.
  final List<Jugada> palabras;

  /// Solo existe si la partida terminó.
  final Desenlace? desenlace;

  Partida._({
    required Diccionario diccionario,
    required this.configuracion,
    required this.estado,
    required this.seq,
    required this.ultimaEscrituraMs,
    required this.semilla,
    required this.turnoDe,
    required Map<Jugador, int> vidas,
    required Map<Jugador, int> puntos,
    required List<Jugada> palabras,
    this.letraObjetivo,
    this.inicioTurnoMs,
    this.deadlineMs,
    List<String> opciones = const [],
    this.pickDeadlineMs,
    this.desenlace,
  })  : _diccionario = diccionario,
        vidas = Map.unmodifiable(vidas),
        puntos = Map.unmodifiable(puntos),
        palabras = List.unmodifiable(palabras),
        opciones = List.unmodifiable(opciones);

  /// Empieza una partida: el rival de [primerTurno] elige la primera letra
  /// (JR-02). Quien llama sortea [primerTurno] (JR-01).
  ///
  /// No hay un cambio de estado anterior, así que la semilla usa [ahoraMs] y
  /// `seq` 0.
  factory Partida.iniciar({
    required Diccionario diccionario,
    required Jugador primerTurno,
    required int ahoraMs,
    ConfiguracionPartida configuracion = ConfiguracionPartida.dosPersonas,
  }) =>
      Partida._(
        diccionario: diccionario,
        configuracion: configuracion,
        // Estado provisional: _reiniciarCadena devuelve el definitivo.
        estado: EstadoPartida.eligiendoLetra,
        seq: 0,
        ultimaEscrituraMs: ahoraMs,
        semilla: Semilla(ultimaEscrituraMs: ahoraMs, seq: 0),
        turnoDe: primerTurno,
        vidas: {for (final j in Jugador.values) j: configuracion.vidasIniciales},
        puntos: {for (final j in Jugador.values) j: 0},
        palabras: const [],
      )._reiniciarCadena(ahoraMs, turnoDe: primerTurno);

  /// Quién elige la letra: quien no va a responder (JR-02, JR-11).
  Jugador get eligeLetra => turnoDe.rival;

  /// Registra la [letra] que escogió [eligeLetra] (JR-02).
  ///
  /// Lanza [ArgumentError] si [letra] no es una de las [opciones].
  ResultadoAccion elegirLetra(String letra, {required int ahoraMs}) {
    _exigir(EstadoPartida.eligiendoLetra, ahoraMs);
    if (!opciones.contains(letra)) {
      throw ArgumentError.value(letra, 'letra', 'no es una de las opciones');
    }
    if (_vencido(ahoraMs)) return const AccionFueraDeTiempo();
    return AccionAceptada(_empezarTurno(letra, ahoraMs));
  }

  /// Registra lo que escribió [turnoDe] (JR-04 a JR-08, JR-13).
  ///
  /// Lanza [StateError] durante la transición: el turno aún no empieza (RF-12).
  ResultadoAccion jugar(String entrada, {required int ahoraMs}) {
    _exigir(EstadoPartida.jugando, ahoraMs);
    if (ahoraMs < inicioTurnoMs!) {
      throw StateError('El turno empieza en $inicioTurnoMs (RF-12).');
    }
    if (_vencido(ahoraMs)) return const AccionFueraDeTiempo();

    final usadas = {for (final jugada in palabras) jugada.palabra};
    final validacion = validarPalabra(
      entrada: entrada,
      letraObjetivo: letraObjetivo!,
      diccionario: _diccionario,
      usadas: usadas,
    );
    return switch (validacion) {
      PalabraRechazada(:final motivo) => JugadaRechazada(motivo),
      PalabraValida(:final palabra) =>
        AccionAceptada(_aceptar(palabra, usadas, ahoraMs)),
    };
  }

  /// Aplica el límite de tiempo si ya venció (JR-10): la elección automática de
  /// la primera opción (JR-02) o la pérdida de una vida (JR-11).
  ///
  /// Si aún no vence devuelve este mismo estado, para que un temporizador que
  /// se adelante no cause un error.
  Partida vencerTiempo({required int ahoraMs}) {
    _exigirEnCurso(ahoraMs);
    if (!_vencido(ahoraMs)) return this;
    if (estado == EstadoPartida.eligiendoLetra) {
      return _empezarTurno(opciones.first, ahoraMs);
    }

    final restantes = {...vidas, turnoDe: vidas[turnoDe]! - 1};
    if (restantes[turnoDe] == 0) {
      return _terminar(ahoraMs,
          motivo: MotivoFin.sinVidas, ganador: turnoDe.rival, vidas: restantes);
    }
    // Quien perdió la vida elige la letra que le toca al rival (JR-11).
    return _reiniciarCadena(ahoraMs, turnoDe: turnoDe.rival, vidas: restantes);
  }

  /// [quien] pierde la partida (JR-12). Puede hacerlo en cualquier momento,
  /// sea o no su turno (RF-10).
  Partida rendirse(Jugador quien, {required int ahoraMs}) {
    _exigirEnCurso(ahoraMs);
    return _terminar(ahoraMs,
        motivo: MotivoFin.rendicion, ganador: quien.rival);
  }

  Partida _aceptar(String palabra, Set<String> usadas, int ahoraMs) {
    final jugada =
        Jugada(jugador: turnoDe, palabra: palabra, puntos: palabra.length);
    final jugadas = [...palabras, jugada];
    final marcador = {...puntos, turnoDe: puntos[turnoDe]! + jugada.puntos};
    if (jugadas.length >= configuracion.limiteDePalabras) {
      return _terminarPorPuntos(ahoraMs, MotivoFin.limiteDePalabras,
          puntos: marcador, palabras: jugadas);
    }

    final semillaNueva = _semillaSiguiente;
    final letra = siguienteLetra(
      palabra: palabra,
      diccionario: _diccionario,
      usadas: usadas,
      semilla: semillaNueva,
      umbral: configuracion.umbralViable,
    );
    if (letra == null) {
      return _terminarPorPuntos(ahoraMs, MotivoFin.sinLetrasViables,
          puntos: marcador, palabras: jugadas);
    }
    return _cambiar(
      ahoraMs,
      estado: EstadoPartida.jugando,
      turnoDe: turnoDe.rival,
      letraObjetivo: letra,
      // Solo cambia si hizo falta la letra de respaldo (JR-07).
      semilla: palabra.endsWith(letra) ? semilla : semillaNueva,
      puntos: marcador,
      palabras: jugadas,
    );
  }

  Partida _empezarTurno(String letra, int ahoraMs) => _cambiar(
        ahoraMs,
        estado: EstadoPartida.jugando,
        letraObjetivo: letra,
      );

  /// Ofrece letras nuevas (JR-02), o termina si no queda ninguna (JR-14).
  Partida _reiniciarCadena(int ahoraMs,
      {required Jugador turnoDe, Map<Jugador, int>? vidas}) {
    final semillaNueva = _semillaSiguiente;
    final letras = opcionesDeLetra(
      semillaNueva,
      letrasViables(
        diccionario: _diccionario,
        usadas: {for (final jugada in palabras) jugada.palabra},
        umbral: configuracion.umbralViable,
      ),
    );
    if (letras.isEmpty) {
      return _terminarPorPuntos(ahoraMs, MotivoFin.sinLetrasViables,
          vidas: vidas);
    }
    return _cambiar(
      ahoraMs,
      estado: EstadoPartida.eligiendoLetra,
      turnoDe: turnoDe,
      semilla: semillaNueva,
      opciones: letras,
      vidas: vidas,
    );
  }

  /// JR-14: gana quien tenga más puntos; si empatan, quien tenga más vidas.
  Partida _terminarPorPuntos(int ahoraMs, MotivoFin motivo,
      {Map<Jugador, int>? puntos,
      Map<Jugador, int>? vidas,
      List<Jugada>? palabras}) {
    Jugador? mayor(Map<Jugador, int> valores) =>
        switch (valores[Jugador.a]!.compareTo(valores[Jugador.b]!)) {
          > 0 => Jugador.a,
          < 0 => Jugador.b,
          _ => null,
        };
    return _terminar(ahoraMs,
        motivo: motivo,
        ganador: mayor(puntos ?? this.puntos) ?? mayor(vidas ?? this.vidas),
        puntos: puntos,
        vidas: vidas,
        palabras: palabras);
  }

  Partida _terminar(int ahoraMs,
          {required MotivoFin motivo,
          required Jugador? ganador,
          Map<Jugador, int>? puntos,
          Map<Jugador, int>? vidas,
          List<Jugada>? palabras}) =>
      _cambiar(
        ahoraMs,
        estado: EstadoPartida.terminada,
        desenlace: Desenlace(ganador: ganador, motivo: motivo),
        puntos: puntos,
        vidas: vidas,
        palabras: palabras,
      );

  /// Único lugar donde nace un estado nuevo: sube [seq] en 1 y guarda la hora
  /// (JR-17), y calcula los límites de tiempo (JR-02, JR-10).
  Partida _cambiar(
    int ahoraMs, {
    required EstadoPartida estado,
    Jugador? turnoDe,
    Semilla? semilla,
    String? letraObjetivo,
    List<String> opciones = const [],
    Map<Jugador, int>? vidas,
    Map<Jugador, int>? puntos,
    List<Jugada>? palabras,
    Desenlace? desenlace,
  }) {
    final jugadas = palabras ?? this.palabras;
    final inicioTurnoMs = estado == EstadoPartida.jugando
        ? ahoraMs + configuracion.transicion.inMilliseconds
        : null;
    return Partida._(
      diccionario: _diccionario,
      configuracion: configuracion,
      estado: estado,
      seq: seq + 1,
      ultimaEscrituraMs: ahoraMs,
      semilla: semilla ?? this.semilla,
      turnoDe: turnoDe ?? this.turnoDe,
      letraObjetivo: letraObjetivo,
      inicioTurnoMs: inicioTurnoMs,
      deadlineMs: inicioTurnoMs == null
          ? null
          : inicioTurnoMs +
              configuracion.tiempoDeTurno(jugadas.length).inMilliseconds,
      opciones: opciones,
      pickDeadlineMs: estado == EstadoPartida.eligiendoLetra
          ? ahoraMs + configuracion.tiempoParaElegir.inMilliseconds
          : null,
      vidas: vidas ?? this.vidas,
      puntos: puntos ?? this.puntos,
      palabras: jugadas,
      desenlace: desenlace,
    );
  }

  /// La semilla del próximo cambio: la hora y el [seq] de antes de hacerlo.
  Semilla get _semillaSiguiente =>
      Semilla(ultimaEscrituraMs: ultimaEscrituraMs, seq: seq);

  /// Un solo corte para los dos límites, sin traslape ni hueco (JR-10): una
  /// acción vale antes de él y el vencimiento vale desde él.
  bool _vencido(int ahoraMs) =>
      ahoraMs >=
      (deadlineMs ?? pickDeadlineMs)! + configuracion.margen.inMilliseconds;

  void _exigir(EstadoPartida esperado, int ahoraMs) {
    if (estado != esperado) {
      throw StateError('La partida está en ${estado.name}.');
    }
    _exigirEnCurso(ahoraMs);
  }

  void _exigirEnCurso(int ahoraMs) {
    if (estado == EstadoPartida.terminada) {
      throw StateError('La partida ya terminó.');
    }
    if (ahoraMs < ultimaEscrituraMs) {
      throw ArgumentError.value(
          ahoraMs, 'ahoraMs', 'es anterior a $ultimaEscrituraMs');
    }
  }
}
