import 'dart:io';

import 'package:cadena_de_palabras/partida/controlador_partida.dart';
import 'package:cadena_de_palabras/partida/reloj_partida.dart';
import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:motor/motor.dart';

import 'apoyo/diccionarios.dart';

void main() {
  /// Ejecuta [cuerpo] con el tiempo simulado. Responde primero el jugador a.
  void conPartida(void Function(FakeAsync, ControladorPartida) cuerpo) =>
      fakeAsync((tiempo) {
        final controlador = ControladorPartida(
          diccionario: diccionarioDePartida(),
          primerTurno: Jugador.a,
        );
        cuerpo(tiempo, controlador);
        controlador.dispose();
        expect(tiempo.pendingTimers, isEmpty);
      });

  test(
    'transición de 3 s después de elegir letra y de cada palabra (RF-12)',
    () {
      conPartida((tiempo, c) {
        expect(c.fase, FasePartida.eligiendoLetra);
        expect(c.activo, Jugador.b);
        expect(c.segundos, 8);
        tiempo.elapse(const Duration(seconds: 2));
        expect(c.segundos, 6);

        c.elegirLetra('c');
        expect(c.fase, FasePartida.transicion);
        expect(c.activo, Jugador.a);
        expect(c.segundos, 3);
        // No se puede jugar antes ni saltarse la espera.
        expect(c.jugar('cbaa'), isFalse);
        tiempo.elapse(const Duration(milliseconds: 2999));
        expect(c.fase, FasePartida.transicion);
        tiempo.elapse(const Duration(milliseconds: 1));
        expect(c.fase, FasePartida.turno);
        expect(c.segundos, 20);

        expect(c.jugar('Cbaa'), isTrue);
        expect(c.fase, FasePartida.transicion);
        expect(c.activo, Jugador.b);
        expect(c.partida.puntos[Jugador.a], 4);
      });
    },
  );

  test('si nadie elige, a los 8 s sale la primera letra (JR-02)', () {
    conPartida((tiempo, c) {
      final primera = c.partida.opciones.first;
      tiempo.elapse(const Duration(seconds: 8));
      expect(c.fase, FasePartida.transicion);
      expect(c.partida.letraObjetivo, primera);
    });
  });

  test('al agotarse el turno se pierde una vida justo en cero (JR-11)', () {
    conPartida((tiempo, c) {
      c.elegirLetra('c');
      tiempo.elapse(const Duration(seconds: 3));
      tiempo.elapse(const Duration(milliseconds: 19999));
      expect(c.fase, FasePartida.turno);
      expect(c.segundos, 1);
      tiempo.elapse(const Duration(milliseconds: 1));
      expect(c.fase, FasePartida.eligiendoLetra);
      expect(c.partida.vidas[Jugador.a], 2);
      // Elige quien perdió la vida.
      expect(c.activo, Jugador.a);
    });
  });

  test('una palabra rechazada dice por qué y no cambia el turno (JR-08)', () {
    conPartida((tiempo, c) {
      c.elegirLetra('c');
      tiempo.elapse(const Duration(seconds: 3));
      expect(c.jugar('abaa'), isFalse);
      expect(c.rechazo, MotivoRechazo.letraIncorrecta);
      expect(c.fase, FasePartida.turno);
      // El motivo no pasa al turno siguiente.
      tiempo.elapse(const Duration(seconds: 20));
      expect(c.rechazo, isNull);
    });
  });

  test('rendirse termina la partida y detiene el reloj (RF-10)', () {
    conPartida((tiempo, c) {
      c.rendirse(Jugador.b);
      expect(c.fase, FasePartida.terminada);
      expect(c.partida.desenlace!.ganador, Jugador.a);
      expect(tiempo.pendingTimers, isEmpty);
      c.rendirse(Jugador.a);
      expect(c.partida.desenlace!.ganador, Jugador.a);
    });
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
    fakeAsync((tiempo) {
      final c = ControladorPartida(
        diccionario: diccionario,
        primerTurno: Jugador.a,
      );
      final letra = c.partida.opciones.first;
      c.elegirLetra(letra);
      tiempo.elapse(const Duration(seconds: 3));
      final palabra = diccionario.masFrecuente(letra, const {})!;
      final reloj = Stopwatch()..start();
      expect(c.jugar('${letra}zzzz'), isFalse);
      expect(c.jugar(palabra), isTrue);
      expect(reloj.elapsedMilliseconds, lessThan(100));
      c.dispose();
    });
  });
}

/// Un cronómetro que avanza a mano.
class _Cronometro extends Fake implements Stopwatch {
  @override
  int elapsedMilliseconds = 0;

  @override
  void start() {}
}
