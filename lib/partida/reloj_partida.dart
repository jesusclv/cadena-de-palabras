/// El reloj de una partida local: el del teléfono (JR-10).
library;

import 'package:clock/clock.dart';

/// Lee la hora una vez y le suma un cronómetro, para que cambiar la hora del
/// teléfono durante la partida no altere los límites.
///
/// El cronómetro se detiene si el teléfono se duerme. Por eso, al volver a la
/// app, se suma lo que haya dormido: apagar la pantalla no pausa el turno
/// (JR-12).
class RelojPartida {
  final Stopwatch _cronometro;
  int _inicioMs = clock.now().millisecondsSinceEpoch;
  (DateTime, int)? _salida;

  RelojPartida({Stopwatch? cronometro})
    : _cronometro = cronometro ?? clock.stopwatch() {
    _cronometro.start();
  }

  int get ahoraMs => _inicioMs + _cronometro.elapsedMilliseconds;

  /// La app dejó de verse.
  void alSalir() => _salida ??= (clock.now(), _cronometro.elapsedMilliseconds);

  /// La app se ve otra vez.
  void alVolver() {
    if (_salida case (final hora, final contado)) {
      final fuera = clock.now().difference(hora).inMilliseconds;
      final dormido = fuera - (_cronometro.elapsedMilliseconds - contado);
      if (dormido > 0) _inicioMs += dormido;
      _salida = null;
    }
  }
}
