/// El reloj de una partida local: el del teléfono (JR-10).
library;

import 'package:clock/clock.dart';

/// Lee la hora una vez y le suma un cronómetro, para que cambiar la hora del
/// teléfono durante la partida no altere los límites.
///
/// Solo sirve contra el bot: se puede pausar (RF-14). En línea manda la hora del
/// servidor y el tiempo nunca se detiene (JR-12).
class RelojPartida {
  final Stopwatch _cronometro;
  final int _inicioMs = clock.now().millisecondsSinceEpoch;

  RelojPartida({Stopwatch? cronometro})
    : _cronometro = cronometro ?? clock.stopwatch() {
    _cronometro.start();
  }

  int get ahoraMs => _inicioMs + _cronometro.elapsedMilliseconds;

  void pausar() => _cronometro.stop();

  /// Sigue desde la hora en que se pausó.
  void continuar() => _cronometro.start();
}
