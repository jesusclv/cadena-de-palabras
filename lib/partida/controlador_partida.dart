/// Une el motor y el bot con el reloj del teléfono (RF-14).
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:motor/motor.dart';

import 'reloj_partida.dart';

/// Quién es quién en una partida contra el bot.
const Jugador persona = Jugador.a;
const Jugador jugadorBot = Jugador.b;

/// Lleva una [Partida] contra el [Bot] y avisa cada vez que cambia, también
/// cada segundo de la cuenta regresiva.
class ControladorPartida extends ChangeNotifier {
  final Bot _bot;
  final RelojPartida _reloj;
  Partida _partida;
  int _ahoraMs;
  Timer? _temporizador;
  MotivoRechazo? _rechazo;
  String? _palabraDelBot;

  /// Lo que hará el bot y cuándo, si le toca y no va a fallar.
  (DecisionBot, int)? _accionDelBot;

  factory ControladorPartida({
    required Bot bot,
    required Diccionario diccionario,
    required Jugador primerTurno,
    ConfiguracionPartida configuracion = ConfiguracionPartida.contraBot,
    RelojPartida? reloj,
  }) {
    final elReloj = reloj ?? RelojPartida();
    final ahoraMs = elReloj.ahoraMs;
    return ControladorPartida._(
      bot,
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

  ControladorPartida._(this._bot, this._reloj, this._ahoraMs, this._partida) {
    _planearBot();
    _programar();
  }

  Partida get partida => _partida;

  /// Por qué se rechazó la última palabra de este turno (JR-08).
  MotivoRechazo? get rechazo => _rechazo;

  /// La palabra que acaba de jugar el bot, durante el turno de la persona. Es
  /// `null` si la cadena se reinició.
  String? get palabraDelBot => _palabraDelBot;

  /// Quién debe actuar: elegir letra o responder.
  Jugador get activo => _partida.estado == EstadoPartida.eligiendoLetra
      ? _partida.eligeLetra
      : _partida.turnoDe;

  bool get terminada => _partida.estado == EstadoPartida.terminada;

  /// Si la persona tiene que escribir una palabra.
  bool get respondeLaPersona =>
      _partida.estado == EstadoPartida.jugando && activo == persona;

  /// Si la persona tiene que elegir la letra del bot (JR-02).
  bool get eligeLaPersona =>
      _partida.estado == EstadoPartida.eligiendoLetra && activo == persona;

  /// Segundos que faltan. Llega a cero justo en el límite (JR-10).
  int get segundos => (_faltanMs / 1000).ceil();

  int? get _limiteMs => _partida.deadlineMs ?? _partida.pickDeadlineMs;

  int get _faltanMs {
    final limite = _limiteMs ?? _ahoraMs;
    return limite > _ahoraMs ? limite - _ahoraMs : 0;
  }

  /// La persona escoge la letra del bot (JR-02).
  void elegirLetra(String letra) {
    _ponerAlDia();
    if (eligeLaPersona) {
      _aplicar(_partida.elegirLetra(letra, ahoraMs: _ahoraMs));
    }
    _avisar();
  }

  /// La persona envía una palabra. Devuelve si se aceptó; si no, [rechazo] dice
  /// por qué.
  bool jugar(String entrada) {
    _ponerAlDia();
    var aceptada = false;
    if (respondeLaPersona) {
      final resultado = _partida.jugar(entrada, ahoraMs: _ahoraMs);
      aceptada = resultado is AccionAceptada;
      _aplicar(resultado);
    }
    _avisar();
    return aceptada;
  }

  /// La persona se rinde, sea o no su turno (RF-10).
  void rendirse() {
    _ponerAlDia();
    if (!terminada) _cambiar(_partida.rendirse(persona, ahoraMs: _ahoraMs));
    _avisar();
  }

  /// La app dejó de verse. El tiempo sigue corriendo (JR-12).
  void alSalir() => _reloj.alSalir();

  /// La app se ve otra vez: ocurre todo lo que tocaba mientras tanto.
  void alVolver() {
    _reloj.alVolver();
    _despertar();
  }

  void _despertar() {
    _ponerAlDia();
    _avisar();
  }

  /// Aplica en orden, cada una a su hora, las acciones del bot y los límites que
  /// ya llegaron. Si la app estuvo dormida, el resultado es el mismo que si
  /// hubiera seguido abierta.
  void _ponerAlDia() {
    _ahoraMs = _reloj.ahoraMs;
    while (_limiteMs != null) {
      if (_accionDelBot case (final decision, final cuandoMs)
          when cuandoMs <= _ahoraMs) {
        _actuarPorElBot(decision, cuandoMs);
      } else if (_limiteMs! <= _ahoraMs) {
        _cambiar(_partida.vencerTiempo(ahoraMs: _limiteMs!));
      } else {
        return;
      }
    }
  }

  void _actuarPorElBot(DecisionBot decision, int cuandoMs) {
    _accionDelBot = null; // Una sola vez, pase lo que pase.
    switch (decision) {
      case BotEligeLetra(:final letra):
        _aplicar(_partida.elegirLetra(letra, ahoraMs: cuandoMs));
      case BotJuega(:final palabra):
        _aplicar(_partida.jugar(palabra, ahoraMs: cuandoMs));
        _palabraDelBot = palabra;
      case BotSinRespuesta():
        break; // Nunca se programa: se espera el límite.
    }
  }

  void _aplicar(ResultadoAccion resultado) {
    switch (resultado) {
      case AccionAceptada(:final partida):
        _cambiar(partida);
      case JugadaRechazada(:final motivo):
        _rechazo = motivo;
      case AccionFueraDeTiempo():
        break; // _ponerAlDia ya aplicó los límites vencidos.
    }
  }

  void _cambiar(Partida partida) {
    _partida = partida;
    _rechazo = null;
    _palabraDelBot = null;
    _planearBot();
  }

  /// Le pide al bot su decisión una sola vez por estado (JR-16).
  void _planearBot() {
    _accionDelBot = null;
    if (terminada || activo != jugadorBot) return;
    final decision = _bot.decidir(_partida, yo: jugadorBot);
    final espera = switch (decision) {
      BotJuega(:final espera) || BotEligeLetra(:final espera) => espera,
      BotSinRespuesta() => null,
    };
    if (espera != null) {
      _accionDelBot = (
        decision,
        _partida.ultimaEscrituraMs + espera.inMilliseconds,
      );
    }
  }

  void _avisar() {
    _programar();
    notifyListeners();
  }

  /// Despierta cuando actúa el bot o cambia el segundo que se ve, que incluye
  /// el límite.
  void _programar() {
    _temporizador?.cancel();
    if (terminada) return;
    final resto = _faltanMs % 1000;
    var esperaMs = resto == 0 ? 1000 : resto;
    if (_accionDelBot case (_, final cuandoMs)
        when cuandoMs - _ahoraMs < esperaMs) {
      esperaMs = cuandoMs - _ahoraMs;
    }
    _temporizador = Timer(Duration(milliseconds: esperaMs), _despertar);
  }

  @override
  void dispose() {
    _temporizador?.cancel();
    super.dispose();
  }
}
