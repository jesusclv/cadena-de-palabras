import 'dart:io';

import 'package:cadena_de_palabras/partida/controlador_partida.dart';
import 'package:cadena_de_palabras/partida/reloj_partida.dart';
import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:motor/motor.dart';

import 'apoyo/diccionarios.dart';

void main() {
  /// Ejecuta [cuerpo] con el tiempo simulado.
  void conPartida(
    void Function(FakeAsync, ControladorPartida) cuerpo, {
    Jugador primerTurno = jugadorBot,
    double fallo = 0,
  }) => fakeAsync((tiempo) {
    final controlador = ControladorPartida(
      bot: botDePrueba(fallo: fallo),
      diccionario: diccionarioDePartida(),
      primerTurno: primerTurno,
    );
    cuerpo(tiempo, controlador);
    controlador.dispose();
    expect(tiempo.pendingTimers, isEmpty);
  });

  /// Avanza de a 100 ms hasta que se cumpla [condicion]. Devuelve cuánto tardó.
  Duration esperar(FakeAsync tiempo, bool Function() condicion) {
    const paso = Duration(milliseconds: 100);
    var total = Duration.zero;
    while (!condicion()) {
      expect(total, lessThan(const Duration(seconds: 30)));
      tiempo.elapse(paso);
      total += paso;
    }
    return total;
  }

  test('la persona elige letra, el bot juega y le toca a la persona', () {
    conPartida((tiempo, c) {
      expect(c.eligeLaPersona, isTrue);
      expect(c.segundos, 8);
      tiempo.elapse(const Duration(seconds: 2));
      expect(c.segundos, 6);

      // Sin transición: el turno del bot arranca enseguida.
      c.elegirLetra('c');
      expect(c.activo, jugadorBot);
      expect(c.segundos, 20);
      // No se puede jugar por él.
      expect(c.jugar('cbaa'), isFalse);

      final tardo = esperar(tiempo, () => c.respondeLaPersona);
      expect(tardo, greaterThanOrEqualTo(const Duration(seconds: 2)));
      expect(tardo, lessThanOrEqualTo(const Duration(seconds: 12)));
      expect(c.partida.palabras.single.jugador, jugadorBot);
      expect(c.palabraDelBot, c.partida.palabras.single.palabra);
      expect(c.palabraDelBot, startsWith('c'));
      expect(c.segundos, 20);

      final palabra = '${c.partida.letraObjetivo}maa';
      expect(c.jugar(palabra), isTrue);
      expect(c.activo, jugadorBot);
      expect(c.palabraDelBot, isNull);
      expect(c.partida.puntos[persona], 4);
    });
  });

  test('si el bot elige, tarda entre 2 s y 4.8 s (JR-16)', () {
    conPartida(primerTurno: persona, (tiempo, c) {
      expect(c.activo, jugadorBot);
      final tardo = esperar(tiempo, () => c.respondeLaPersona);
      expect(tardo, greaterThanOrEqualTo(const Duration(seconds: 2)));
      expect(tardo, lessThanOrEqualTo(const Duration(milliseconds: 4800)));
      expect(c.palabraDelBot, isNull);
    });
  });

  test('si la persona no elige, a los 8 s sale la primera letra (JR-02)', () {
    conPartida((tiempo, c) {
      final primera = c.partida.opciones.first;
      tiempo.elapse(const Duration(seconds: 8));
      expect(c.activo, jugadorBot);
      expect(c.partida.letraObjetivo, primera);
    });
  });

  test('al agotarse el turno se pierde una vida justo en cero (JR-11)', () {
    conPartida(primerTurno: persona, (tiempo, c) {
      esperar(tiempo, () => c.respondeLaPersona);
      final faltan = c.partida.deadlineMs! - clock.now().millisecondsSinceEpoch;
      tiempo.elapse(Duration(milliseconds: faltan - 1));
      expect(c.respondeLaPersona, isTrue);
      expect(c.segundos, 1);
      tiempo.elapse(const Duration(milliseconds: 1));
      expect(c.partida.vidas, {persona: 2, jugadorBot: 3});
      // Elige quien perdió la vida.
      expect(c.eligeLaPersona, isTrue);
    });
  });

  test('si el bot falla, espera el límite, pierde una vida y elige', () {
    conPartida(fallo: 1, (tiempo, c) {
      c.elegirLetra('c');
      tiempo.elapse(const Duration(milliseconds: 19999));
      expect(c.partida.vidas[jugadorBot], 3);
      tiempo.elapse(const Duration(milliseconds: 1));
      expect(c.partida.vidas[jugadorBot], 2);
      expect(c.partida.estado, EstadoPartida.eligiendoLetra);
      expect(c.activo, jugadorBot);
    });
  });

  test('una palabra rechazada dice por qué y no cambia el turno (JR-08)', () {
    conPartida(primerTurno: persona, (tiempo, c) {
      esperar(tiempo, () => c.respondeLaPersona);
      expect(c.jugar('zzz'), isFalse);
      expect(c.rechazo, MotivoRechazo.letraIncorrecta);
      expect(c.respondeLaPersona, isTrue);
      // El motivo no pasa a la fase siguiente.
      tiempo.elapse(const Duration(seconds: 20));
      expect(c.rechazo, isNull);
    });
  });

  test('rendirse termina la partida y detiene el reloj (RF-10)', () {
    for (final primerTurno in Jugador.values) {
      conPartida(primerTurno: primerTurno, (tiempo, c) {
        c.rendirse();
        expect(c.terminada, isTrue);
        expect(c.partida.desenlace!.ganador, jugadorBot);
        expect(tiempo.pendingTimers, isEmpty);
        c.rendirse();
        expect(c.jugar('cbaa'), isFalse);
      });
    }
  });

  test('volver después de un rato da lo mismo que haberse quedado (JR-12)', () {
    fakeAsync((_) {
      for (var semilla = 0; semilla < 20; semilla++) {
        ControladorPartida crear(_RelojManual reloj) => ControladorPartida(
          bot: botDePrueba(semilla: semilla, fallo: 0.3),
          diccionario: diccionarioDePartida(),
          primerTurno: Jugador.values[semilla % 2],
          reloj: reloj,
        );
        final relojAbierta = _RelojManual();
        final abierta = crear(relojAbierta);
        for (var i = 0; i < 600; i++) {
          relojAbierta.ahoraMs += 100;
          abierta.alVolver();
        }
        final relojDormida = _RelojManual();
        final dormida = crear(relojDormida);
        relojDormida.ahoraMs += 60000;
        dormida.alVolver();

        expect(dormida.partida.seq, greaterThan(3));
        expect(dormida.partida.seq, abierta.partida.seq);
        expect(dormida.partida.vidas, abierta.partida.vidas);
        expect(dormida.partida.deadlineMs, abierta.partida.deadlineMs);
        expect(
          dormida.partida.palabras.map((j) => j.palabra),
          abierta.partida.palabras.map((j) => j.palabra),
        );
        abierta.dispose();
        dormida.dispose();
      }
    });
  });

  test('una partida entera contra cada nivel termina', () {
    for (final nivel in NivelBot.values) {
      fakeAsync((tiempo) {
        final diccionario = diccionarioDePartida();
        final c = ControladorPartida(
          bot: botDePrueba(nivel: nivel, fallo: 0.1),
          diccionario: diccionario,
          primerTurno: persona,
        );
        for (var paso = 0; paso < 5000 && !c.terminada; paso++) {
          tiempo.elapse(const Duration(milliseconds: 500));
          if (c.eligeLaPersona) c.elegirLetra(c.partida.opciones.last);
          if (c.respondeLaPersona) {
            final usadas = {for (final j in c.partida.palabras) j.palabra};
            final letra = c.partida.letraObjetivo!;
            expect(c.jugar(diccionario.masFrecuente(letra, usadas)!), isTrue);
          }
        }
        expect(c.terminada, isTrue);
        c.dispose();
      });
    }
  });

  group('reloj', () {
    test('cambiar la hora del teléfono no altera la partida', () {
      var hora = DateTime(2026, 12, 28, 12);
      withClock(Clock(() => hora), () {
        final cronometro = _Cronometro();
        final reloj = RelojPartida(cronometro: cronometro);
        final inicio = reloj.ahoraMs;
        hora = hora.subtract(const Duration(hours: 1));
        cronometro.elapsedMilliseconds = 5000;
        expect(reloj.ahoraMs - inicio, 5000);
      });
    });

    test('apagar la pantalla no pausa el turno (JR-12)', () {
      var hora = DateTime(2026, 12, 28, 12);
      withClock(Clock(() => hora), () {
        final cronometro = _Cronometro();
        final reloj = RelojPartida(cronometro: cronometro);
        final inicio = reloj.ahoraMs;
        reloj.alSalir();
        // Pasan 60 s, pero el cronómetro solo cuenta 4: el teléfono durmió 56.
        hora = hora.add(const Duration(seconds: 60));
        cronometro.elapsedMilliseconds = 4000;
        reloj.alVolver();
        expect(reloj.ahoraMs - inicio, 60000);

        // Atrasar la hora mientras tanto no devuelve tiempo.
        reloj.alSalir();
        hora = hora.subtract(const Duration(hours: 1));
        cronometro.elapsedMilliseconds = 5000;
        reloj.alVolver();
        expect(reloj.ahoraMs - inicio, 61000);
      });
    });
  });

  test('responde en menos de 100 ms con el diccionario real (RF-16)', () {
    final diccionario = DiccionarioCompacto(
      File('assets/diccionario/diccionario.bin').readAsBytesSync(),
    );
    final comunes = ListaComun(
      File('assets/diccionario/comunes.bin').readAsBytesSync(),
    );
    // El difícil es el que más calcula, y decide al aceptarse la palabra.
    fakeAsync((tiempo) {
      final c = ControladorPartida(
        bot: Bot(
          nivel: NivelBot.dificil,
          comunes: comunes,
          diccionario: diccionario,
        ),
        diccionario: diccionario,
        primerTurno: persona,
      );
      esperar(tiempo, () => c.respondeLaPersona);
      final letra = c.partida.letraObjetivo!;
      final palabra = diccionario.masFrecuente(letra, const {})!;
      final reloj = Stopwatch()..start();
      expect(c.jugar('${letra}zzzz'), isFalse);
      expect(c.jugar(palabra), isTrue);
      expect(reloj.elapsedMilliseconds, lessThan(100));
      c.dispose();
    });
  });
}

/// Un reloj que avanza a mano.
class _RelojManual extends Fake implements RelojPartida {
  @override
  int ahoraMs = 1800000000000;

  @override
  void alVolver() {}
}

/// Un cronómetro que avanza a mano.
class _Cronometro extends Fake implements Stopwatch {
  @override
  int elapsedMilliseconds = 0;

  @override
  void start() {}
}
