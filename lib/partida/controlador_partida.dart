/// Une el motor con el reloj del teléfono en una partida local (RF-12).
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:motor/motor.dart';

import 'reloj_partida.dart';

/// Lo que muestra la pantalla de partida.
enum FasePartida {
  /// [Partida.eligeLetra] escoge una de las 4 letras (JR-02).
  eligiendoLetra,

  /// «Pasa el teléfono a…»: el reloj del turno aún no arranca (RF-12).
  transicion,

  /// [Partida.turnoDe] responde contra reloj.
  turno,

  terminada,
}

/// Lleva una [Partida] y avisa cada vez que cambia, también cada segundo de la
/// cuenta regresiva.
class ControladorPartida extends ChangeNotifier {
  final RelojPartida _reloj;
  Partida _partida;
  int _ahoraMs;
  Timer? _temporizador;
  MotivoRechazo? _rechazo;

  factory ControladorPartida({
    required Diccionario diccionario,
    required Jugador primerTurno,
    ConfiguracionPartida configuracion = ConfiguracionPartida.dosPersonas,
    RelojPartida? reloj,
  }) {
    final elReloj = reloj ?? RelojPartida();
    final ahoraMs = elReloj.ahoraMs;
    return ControladorPartida._(
      elReloj,
      ahoraMs,
      Partida.iniciar(
        diccionario: diccionario,
        primerTurno: primerTurno,
        ahoraMs: ahoraMs,
        configuracion: configuracion,
      ),
    );
  }

  ControladorPartida._(this._reloj, this._ahoraMs, this._partida) {
    _programar();
  }

  Partida get partida => _partida;

  /// Por qué se rechazó la última palabra de este turno (JR-08).
  MotivoRechazo? get rechazo => _rechazo;

  FasePartida get fase => switch (_partida.estado) {
    EstadoPartida.eligiendoLetra => FasePartida.eligiendoLetra,
    EstadoPartida.jugando when _ahoraMs < _partida.inicioTurnoMs! =>
      FasePartida.transicion,
    EstadoPartida.jugando => FasePartida.turno,
    EstadoPartida.terminada => FasePartida.terminada,
  };

  /// Quién tiene el teléfono o está por recibirlo.
  Jugador get activo => _partida.estado == EstadoPartida.eligiendoLetra
      ? _partida.eligeLetra
      : _partida.turnoDe;

  /// Segundos que faltan en esta fase. Llega a cero justo en el límite (JR-10).
  int get segundos => (_faltanMs / 1000).ceil();

  int get _faltanMs {
    final limite = switch (fase) {
      FasePartida.eligiendoLetra => _partida.pickDeadlineMs!,
      FasePartida.transicion => _partida.inicioTurnoMs!,
      FasePartida.turno => _partida.deadlineMs!,
      FasePartida.terminada => _ahoraMs,
    };
    return limite > _ahoraMs ? limite - _ahoraMs : 0;
  }

  /// Escoge la letra del rival (JR-02).
  void elegirLetra(String letra) {
    if (fase != FasePartida.eligiendoLetra) return;
    _aplicar(_partida.elegirLetra(letra, ahoraMs: _reloj.ahoraMs));
  }

  /// Envía una palabra. Devuelve si se aceptó; si no, [rechazo] dice por qué.
  bool jugar(String entrada) {
    if (fase != FasePartida.turno) return false;
    final resultado = _partida.jugar(entrada, ahoraMs: _reloj.ahoraMs);
    _aplicar(resultado);
    return resultado is AccionAceptada;
  }

  /// [quien] pierde la partida (RF-10).
  void rendirse(Jugador quien) {
    if (fase == FasePartida.terminada) return;
    _partida = _partida.rendirse(quien, ahoraMs: _reloj.ahoraMs);
    _avanzar();
  }

  /// La app dejó de verse. El tiempo sigue corriendo (JR-12).
  void alSalir() => _reloj.alSalir();

  /// La app se ve otra vez: aplica el límite que haya vencido mientras tanto.
  void alVolver() {
    _reloj.alVolver();
    _avanzar();
  }

  void _aplicar(ResultadoAccion resultado) {
    _rechazo = null;
    switch (resultado) {
      case AccionAceptada(:final partida):
        _partida = partida;
      case JugadaRechazada(:final motivo):
        _rechazo = motivo;
      case AccionFueraDeTiempo():
        break; // _avanzar aplica el vencimiento.
    }
    _avanzar();
  }

  void _avanzar() {
    _ahoraMs = _reloj.ahoraMs;
    if (_partida.estado != EstadoPartida.terminada) {
      final siguiente = _partida.vencerTiempo(ahoraMs: _ahoraMs);
      if (siguiente.seq != _partida.seq) _rechazo = null;
      _partida = siguiente;
    }
    _programar();
    notifyListeners();
  }

  /// Despierta cuando cambia el segundo que se ve, que incluye el límite.
  void _programar() {
    _temporizador?.cancel();
    if (fase == FasePartida.terminada) return;
    final resto = _faltanMs % 1000;
    _temporizador = Timer(
      Duration(milliseconds: resto == 0 ? 1000 : resto),
      _avanzar,
    );
  }

  @override
  void dispose() {
    _temporizador?.cancel();
    super.dispose();
  }
}
