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
      expect(c.segundos, 15);
      // No se puede jugar por él.
      expect(c.jugar('cbaa'), isFalse);

      final tardo = esperar(tiempo, () => c.respondeLaPersona);
      expect(tardo, greaterThanOrEqualTo(const Duration(seconds: 2)));
      expect(tardo, lessThanOrEqualTo(const Duration(seconds: 9)));
      expect(c.partida.palabras.single.jugador, jugadorBot);
      expect(c.palabraDelBot, c.partida.palabras.single.palabra);
      expect(c.palabraDelBot, startsWith('c'));
      expect(c.segundos, 15);

      final palabra = '${c.partida.inicioObjetivo}maa';
      expect(c.jugar(palabra), isTrue);
      expect(c.activo, jugadorBot);
      expect(c.palabraDelBot, isNull);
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
      expect(c.partida.inicioObjetivo, primera);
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
      tiempo.elapse(const Duration(milliseconds: 14999));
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
      expect(c.rechazo, MotivoRechazo.inicioIncorrecto);
      expect(c.respondeLaPersona, isTrue);
      // El motivo no pasa a la fase siguiente.
      tiempo.elapse(const Duration(seconds: 15));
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

  test('un temporizador atrasado da lo mismo que uno puntual', () {
    Partida trasUnMinuto(int semilla, void Function(FakeAsync) esperar) =>
        fakeAsync((tiempo) {
          final c = ControladorPartida(
            bot: botDePrueba(semilla: semilla, fallo: 0.3),
            diccionario: diccionarioDePartida(),
            primerTurno: Jugador.values[semilla % 2],
          );
          esperar(tiempo);
          c.dispose();
          return c.partida;
        }, initialTime: DateTime(2026, 12, 28, 12));

    for (var semilla = 0; semilla < 20; semilla++) {
      final puntual = trasUnMinuto(
        semilla,
        (tiempo) => tiempo.elapse(const Duration(minutes: 1)),
      );
      final atrasada = trasUnMinuto(
        semilla,
        (tiempo) => tiempo
          ..elapseBlocking(const Duration(minutes: 1))
          ..elapse(Duration.zero),
      );
      expect(atrasada.seq, greaterThan(3));
      expect(atrasada.seq, puntual.seq);
      expect(atrasada.vidas, puntual.vidas);
      expect(atrasada.deadlineMs, puntual.deadlineMs);
      expect(
        atrasada.palabras.map((j) => j.palabra),
        puntual.palabras.map((j) => j.palabra),
      );
    }
  });

  group('pausa (RF-14)', () {
    const unaHora = Duration(hours: 1);

    test('el turno sigue con el tiempo que le quedaba', () {
      conPartida(primerTurno: persona, (tiempo, c) {
        esperar(tiempo, () => c.respondeLaPersona);
        tiempo.elapse(const Duration(seconds: 3));
        final segundos = c.segundos;
        final letra = c.partida.inicioObjetivo!;

        c.pausar();
        expect(c.enPausa, isTrue);
        expect(tiempo.pendingTimers, isEmpty);
        tiempo.elapse(unaHora);
        expect(c.segundos, segundos);
        expect(c.partida.vidas[persona], 3);
        // En pausa no se juega.
        expect(c.jugar('${letra}maa'), isFalse);

        c.continuar();
        expect(c.enPausa, isFalse);
        expect(c.segundos, segundos);
        tiempo.elapse(const Duration(seconds: 1));
        expect(c.segundos, segundos - 1);
        expect(c.jugar('${letra}maa'), isTrue);
      });
    });

    test('también se detienen el bot y la elección de letra', () {
      conPartida((tiempo, c) {
        c.pausar();
        tiempo.elapse(unaHora);
        c.elegirLetra('c');
        expect(c.eligeLaPersona, isTrue);
        expect(c.segundos, 8);
        c.continuar();

        c.elegirLetra('c');
        tiempo.elapse(const Duration(seconds: 1));
        c.pausar();
        tiempo.elapse(unaHora);
        expect(c.partida.palabras, isEmpty);
        expect(c.segundos, 14);
        c.continuar();
        esperar(tiempo, () => c.respondeLaPersona);
        expect(c.partida.palabras, hasLength(1));
      });
    });

    test('pausar muchas veces no cambia la partida', () {
      Partida jugar({required bool conPausas}) => fakeAsync((tiempo) {
        final c = ControladorPartida(
          bot: botDePrueba(fallo: 0.3),
          diccionario: diccionarioDePartida(),
          primerTurno: persona,
        );
        for (var i = 0; i < 600; i++) {
          tiempo.elapse(const Duration(milliseconds: 100));
          if (conPausas && i % 7 == 0) {
            c
              ..pausar()
              ..pausar(); // La segunda no hace nada.
            tiempo.elapse(const Duration(milliseconds: 12345));
            c
              ..continuar()
              ..continuar();
          }
        }
        c.dispose();
        return c.partida;
      }, initialTime: DateTime(2026, 12, 28, 12));

      final seguida = jugar(conPausas: false);
      final pausada = jugar(conPausas: true);
      expect(pausada.seq, greaterThan(3));
      expect(pausada.seq, seguida.seq);
      expect(pausada.vidas, seguida.vidas);
      expect(pausada.deadlineMs, seguida.deadlineMs);
    });

    test('en pausa se puede rendir, y al terminar ya no hay pausa', () {
      conPartida((tiempo, c) {
        c.pausar();
        c.rendirse();
        expect(c.terminada, isTrue);
        expect(c.enPausa, isFalse);
        c.pausar();
        expect(c.enPausa, isFalse);
        expect(tiempo.pendingTimers, isEmpty);
      });
    });
  });

  test('una partida entera termina', () {
    fakeAsync((tiempo) {
      final diccionario = diccionarioDePartida();
      final c = ControladorPartida(
        bot: botDePrueba(fallo: 0.1),
        diccionario: diccionario,
        primerTurno: persona,
      );
      for (var paso = 0; paso < 5000 && !c.terminada; paso++) {
        tiempo.elapse(const Duration(milliseconds: 500));
        if (c.eligeLaPersona) c.elegirLetra(c.partida.opciones.last);
        if (c.respondeLaPersona) {
          final usadas = {for (final j in c.partida.palabras) j.palabra};
          final inicio = c.partida.inicioObjetivo!;
          expect(c.jugar(sinUsar(diccionario, inicio, usadas)), isTrue);
        }
      }
      expect(c.terminada, isTrue);
      c.dispose();
    });
  });

  test('avisa 3 s al subir de etapa, y la pausa lo quita (JR-09)', () {
    fakeAsync((tiempo) {
      final diccionario = DiccionarioCompacto(
        codificarDiccionario(palabrasDeVariasLetras, version: 1),
      );
      final c = ControladorPartida(
        bot: Bot(
          comunes: ListaComun(
            codificarListaComun({
              for (final p in palabrasDeVariasLetras) p: 1,
            }, version: 1),
          ),
          diccionario: diccionario,
          configuracion: const ConfiguracionBot(
            etapas: [EtapaBot(fallo: 0, rango: 1, candidatas: 1)],
          ),
        ),
        diccionario: diccionario,
        primerTurno: persona,
        configuracion: const ConfiguracionPartida(minimoConVariasLetras: 1),
      );
      final avisos = <(int, int, int)>[];
      while (c.partida.palabras.length < 32) {
        esperar(tiempo, () => c.respondeLaPersona);
        final usadas = {for (final j in c.partida.palabras) j.palabra};
        final inicio = c.partida.inicioObjetivo!;
        final antes = c.partida.palabras.length;
        expect(c.jugar(sinUsar(diccionario, inicio, usadas)), isTrue);
        // La persona juega las pares: cada etapa empieza en una impar.
        final cambio = c.cambioDeEtapa;
        if (cambio != null) {
          avisos.add((antes + 2, cambio.nueva.letras, cambio.nueva.desde));
          expect(cambio.anterior.desde, cambio.nueva.desde - 10);
        }
      }
      expect(avisos.map((a) => a.$3).toSet(), {11, 21, 31});
      c.dispose();
    });

    conPartida((tiempo, c) => expect(c.cambioDeEtapa, isNull));

    fakeAsync((tiempo) {
      final c = ControladorPartida(
        bot: botDePrueba(),
        diccionario: diccionarioDePartida(),
        primerTurno: persona,
        configuracion: const ConfiguracionPartida(
          etapas: [
            Etapa(desde: 1, letras: 1, tiempo: Duration(seconds: 15)),
            Etapa(desde: 2, letras: 1, tiempo: Duration(seconds: 12)),
          ],
        ),
      );
      esperar(tiempo, () => c.respondeLaPersona);
      expect(c.cambioDeEtapa, isNull);
      expect(c.jugar('${c.partida.inicioObjetivo}maa'), isTrue);
      expect(c.cambioDeEtapa!.nueva.tiempo.inSeconds, 12);
      c.pausar();
      expect(c.cambioDeEtapa, isNull);
      c.continuar();
      tiempo.elapse(const Duration(milliseconds: 1500));
      expect(c.cambioDeEtapa, isNotNull);
      tiempo.elapse(const Duration(milliseconds: 1600));
      expect(c.cambioDeEtapa, isNull);
      c.dispose();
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
  });

  test('responde en menos de 100 ms con el diccionario real (RF-16)', () {
    final diccionario = DiccionarioCompacto(
      File('assets/diccionario/diccionario.bin').readAsBytesSync(),
    );
    final comunes = ListaComun(
      File('assets/diccionario/comunes.bin').readAsBytesSync(),
    );
    // El que busca finales difíciles es el que más calcula, y decide al aceptarse
    // la palabra.
    fakeAsync((tiempo) {
      final c = ControladorPartida(
        bot: Bot(
          comunes: comunes,
          diccionario: diccionario,
          configuracion: ConfiguracionBot(
            etapas: [const ConfiguracionBot().etapas.last],
          ),
        ),
        diccionario: diccionario,
        primerTurno: persona,
      );
      esperar(tiempo, () => c.respondeLaPersona);
      final letra = c.partida.inicioObjetivo!;
      final palabra = sinUsar(diccionario, letra, const {});
      final reloj = Stopwatch()..start();
      expect(c.jugar('${letra}zzzz'), isFalse);
      expect(c.jugar(palabra), isTrue);
      expect(reloj.elapsedMilliseconds, lessThan(100));
      c.dispose();
    });
  });
}

/// Cualquier palabra del [diccionario] con [letra] que no esté en [usadas].
String sinUsar(
  DiccionarioCompacto diccionario,
  String letra,
  Set<String> usadas,
) => diccionario.palabras.firstWhere(
  (palabra) => palabra.startsWith(letra) && !usadas.contains(palabra),
);

/// Un cronómetro que avanza a mano.
class _Cronometro extends Fake implements Stopwatch {
  @override
  int elapsedMilliseconds = 0;

  @override
  void start() {}
}
