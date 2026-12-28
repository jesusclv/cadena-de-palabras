import 'package:motor/motor.dart';
import 'package:test/test.dart';

import 'apoyo/diccionario_en_memoria.dart';

/// JR-09 a JR-14, RF-10 y RF-12: partida local.
void main() {
  const inicio = 1767000000000;
  const a = Jugador.a;
  const b = Jugador.b;

  /// [cantidad] palabras inventadas de 3 letras: [primera], otra y [ultima].
  List<String> palabrasCon(String primera, String ultima, int cantidad) =>
      [for (var i = 0; i < cantidad; i++) '$primera${alfabeto[i]}$ultima'];

  /// Todas las palabras de 3 letras con a, b, c, d, e y f en los extremos.
  const extremos = ['a', 'b', 'c', 'd', 'e', 'f'];
  final amplio = DiccionarioEnMemoria([
    for (final primera in extremos)
      for (final ultima in extremos) ...palabrasCon(primera, ultima, 27),
  ]);

  Partida iniciar({
    Diccionario? diccionario,
    Jugador primerTurno = a,
    ConfiguracionPartida configuracion = ConfiguracionPartida.contraBot,
  }) =>
      Partida.iniciar(
        diccionario: diccionario ?? amplio,
        primerTurno: primerTurno,
        ahoraMs: inicio,
        configuracion: configuracion,
      );

  Partida aceptada(ResultadoAccion resultado) =>
      (resultado as AccionAceptada).partida;

  /// Elige la primera opción en el mismo instante en que se ofrecen.
  Partida elegir(Partida partida) => aceptada(partida
      .elegirLetra(partida.opciones.first, ahoraMs: partida.ultimaEscrituraMs));

  Partida jugar(Partida partida, String palabra) =>
      aceptada(partida.jugar(palabra, ahoraMs: partida.inicioTurnoMs!));

  /// Juega cualquier palabra válida que no se haya usado.
  Partida jugarAlgo(Partida partida) {
    final usadas = {for (final jugada in partida.palabras) jugada.palabra};
    for (final ultima in extremos) {
      for (final palabra in palabrasCon(partida.letraObjetivo!, ultima, 27)) {
        if (!usadas.contains(palabra)) return jugar(partida, palabra);
      }
    }
    throw StateError('No quedan palabras.');
  }

  Partida jugarVarias(Partida partida, int cantidad) {
    var actual = partida;
    for (var i = 0; i < cantidad; i++) {
      actual = jugarAlgo(actual);
    }
    return actual;
  }

  /// Deja que venza el límite actual y, si toca, elige otra letra.
  Partida perderVida(Partida partida) {
    final vencida = partida.vencerTiempo(ahoraMs: partida.deadlineMs!);
    return vencida.estado == EstadoPartida.eligiendoLetra
        ? elegir(vencida)
        : vencida;
  }

  group('inicio y elección de letra (JR-01, JR-02)', () {
    test('elige quien no va a responder, entre 4 letras y con 8 s', () {
      final partida = iniciar(primerTurno: b);
      expect(partida.estado, EstadoPartida.eligiendoLetra);
      expect(partida.turnoDe, b);
      expect(partida.eligeLetra, a);
      expect(partida.opciones, hasLength(4));
      expect(partida.pickDeadlineMs, inicio + 8000);
      expect(partida.deadlineMs, isNull);
      expect(partida.letraObjetivo, isNull);
      expect(partida.vidas, {a: 3, b: 3});
      expect(partida.puntos, {a: 0, b: 0});
    });

    test('las opciones salen de JR-18 con la hora del teléfono y seq 0', () {
      final partida = iniciar();
      expect(partida.semilla.ultimaEscrituraMs, inicio);
      expect(partida.semilla.seq, 0);
      expect(
          partida.opciones,
          opcionesDeLetra(
              const Semilla(ultimaEscrituraMs: inicio, seq: 0), extremos));
    });

    test('empieza el turno con la letra elegida', () {
      final partida = iniciar();
      final elegida = partida.opciones[2];
      final turno =
          aceptada(partida.elegirLetra(elegida, ahoraMs: inicio + 5000));
      expect(turno.estado, EstadoPartida.jugando);
      expect(turno.turnoDe, a);
      expect(turno.letraObjetivo, elegida);
      expect(turno.inicioTurnoMs, inicio + 5000);
      expect(turno.deadlineMs, inicio + 25000);
      expect(turno.opciones, isEmpty);
      expect(turno.pickDeadlineMs, isNull);
    });

    test('a los 8 s exactos ya no se puede elegir y queda la primera', () {
      final partida = iniciar();
      final letra = partida.opciones.last;
      expect(partida.elegirLetra(letra, ahoraMs: inicio + 7999),
          isA<AccionAceptada>());
      expect(partida.elegirLetra(letra, ahoraMs: inicio + 8000),
          isA<AccionFueraDeTiempo>());

      expect(partida.vencerTiempo(ahoraMs: inicio + 7999), same(partida));
      final turno = partida.vencerTiempo(ahoraMs: inicio + 8000);
      expect(turno.letraObjetivo, partida.opciones.first);
      expect(turno.vidas, {a: 3, b: 3});
    });

    test('rechaza una letra que no se ofreció', () {
      expect(() => iniciar().elegirLetra('z', ahoraMs: inicio),
          throwsArgumentError);
    });

    test('con menos de 4 letras viables las ofrece todas', () {
      final partida = iniciar(
          diccionario: DiccionarioEnMemoria(
              [...palabrasCon('a', 'b', 5), ...palabrasCon('b', 'a', 5)]));
      expect(partida.opciones, unorderedEquals(['a', 'b']));
    });
  });

  group('tiempo por turno (JR-09)', () {
    test('baja 1 s cada 5 palabras, con mínimo de 8 s', () {
      const configuracion = ConfiguracionPartida();
      for (final (aceptadas, segundos) in [
        (0, 20), (4, 20), (5, 19), (9, 19), (10, 18), //
        (55, 9), (59, 9), (60, 8), (65, 8), (500, 8),
      ]) {
        expect(configuracion.tiempoDeTurno(aceptadas).inSeconds, segundos,
            reason: '$aceptadas palabras');
      }
    });

    test('cuenta las palabras de los dos jugadores', () {
      final cuatro = jugarVarias(elegir(iniciar()), 4);
      expect(cuatro.deadlineMs! - cuatro.inicioTurnoMs!, 20000);
      final cinco = jugarAlgo(cuatro);
      expect(cinco.deadlineMs! - cinco.inicioTurnoMs!, 19000);
    });

    test('perder una vida no reinicia la cuenta', () {
      final partida = perderVida(jugarVarias(elegir(iniciar()), 5));
      expect(partida.vidas.values, contains(2));
      expect(partida.deadlineMs! - partida.inicioTurnoMs!, 19000);
    });
  });

  group('límite del turno (JR-10)', () {
    for (final (margen, corte) in [(0, 20000), (1000, 21000)]) {
      test('con margen de $margen ms, nunca valen las dos acciones ni ninguna',
          () {
        final turno = elegir(iniciar(
            configuracion:
                ConfiguracionPartida(margen: Duration(milliseconds: margen))));
        final palabra = '${turno.letraObjetivo}aa';
        // El margen no cambia lo que muestra la cuenta en pantalla.
        expect(turno.deadlineMs, inicio + 20000);
        for (final (transcurrido, vale) in [
          (0, true), (corte - 1, true), (corte, false), (corte + 1, false), //
        ]) {
          final ahoraMs = inicio + transcurrido;
          expect(turno.jugar(palabra, ahoraMs: ahoraMs),
              vale ? isA<AccionAceptada>() : isA<AccionFueraDeTiempo>(),
              reason: '$transcurrido');
          expect(identical(turno.vencerTiempo(ahoraMs: ahoraMs), turno), vale,
              reason: '$transcurrido');
        }
      });
    }

    test('el margen también se aplica a la elección de letra', () {
      final partida = iniciar(
          configuracion:
              const ConfiguracionPartida(margen: Duration(seconds: 1)));
      final letra = partida.opciones.first;
      expect(partida.pickDeadlineMs, inicio + 8000);
      expect(partida.elegirLetra(letra, ahoraMs: inicio + 8999),
          isA<AccionAceptada>());
      expect(partida.elegirLetra(letra, ahoraMs: inicio + 9000),
          isA<AccionFueraDeTiempo>());
    });

    test('las partidas locales no tienen margen', () {
      expect(ConfiguracionPartida.dosPersonas.margen, Duration.zero);
      expect(ConfiguracionPartida.contraBot.margen, Duration.zero);
    });
  });

  group('transición al pasar el teléfono (RF-12)', () {
    final turno =
        elegir(iniciar(configuracion: ConfiguracionPartida.dosPersonas));

    test('después de una palabra, el reloj arranca a los 3 s', () {
      final siguiente = jugar(turno, '${turno.letraObjetivo}aa');
      final jugadaMs = siguiente.ultimaEscrituraMs;
      expect(siguiente.inicioTurnoMs, jugadaMs + 3000);
      expect(siguiente.deadlineMs, jugadaMs + 23000);
      expect(() => siguiente.jugar('aba', ahoraMs: jugadaMs + 2999),
          throwsStateError);
      expect(siguiente.jugar('aba', ahoraMs: jugadaMs + 3000),
          isA<AccionAceptada>());
    });

    test('después de elegir la letra, también', () {
      expect(turno.inicioTurnoMs, inicio + 3000);
      expect(turno.deadlineMs, inicio + 23000);
      expect(() => turno.jugar('${turno.letraObjetivo}aa', ahoraMs: inicio + 2999),
          throwsStateError);
    });

    test('después de la elección automática, también', () {
      final eleccion = iniciar(configuracion: ConfiguracionPartida.dosPersonas);
      final automatica = eleccion.vencerTiempo(ahoraMs: inicio + 8000);
      expect(automatica.inicioTurnoMs, inicio + 11000);
      expect(automatica.deadlineMs, inicio + 31000);
    });

    test('perder una vida no la provoca: elige quien tiene el teléfono', () {
      final eleccion = turno.vencerTiempo(ahoraMs: turno.deadlineMs!);
      expect(eleccion.pickDeadlineMs, turno.deadlineMs! + 8000);
    });

    test('una palabra rechazada no la provoca', () {
      final inicioTurnoMs = turno.inicioTurnoMs!;
      expect(turno.jugar('zzz', ahoraMs: inicioTurnoMs), isA<JugadaRechazada>());
      expect(
          turno.jugar('${turno.letraObjetivo}aa', ahoraMs: inicioTurnoMs + 1),
          isA<AccionAceptada>());
    });

    test('contra el bot no hay transición', () {
      final partida = elegir(iniciar());
      final siguiente = jugar(partida, '${partida.letraObjetivo}aa');
      expect(partida.inicioTurnoMs, inicio);
      expect(siguiente.inicioTurnoMs, siguiente.ultimaEscrituraMs);
    });
  });

  group('jugadas (JR-04 a JR-08, JR-13)', () {
    test('ejemplo de la sección 3.2', () {
      final diccionario = DiccionarioEnMemoria([
        'Lupita', 'apple', 'español', //
        for (final letra in ['a', 'e', 'l']) ...palabrasCon(letra, 'l', 6),
      ]);
      final eleccion = iniciar(diccionario: diccionario);
      var partida =
          aceptada(eleccion.elegirLetra('l', ahoraMs: inicio));
      partida = jugar(partida, 'Lupita');
      expect((partida.puntos[a], partida.letraObjetivo), (6, 'a'));
      partida = jugar(partida, 'apple');
      expect((partida.puntos[b], partida.letraObjetivo), (5, 'e'));
      partida = jugar(partida, 'español');
      expect((partida.puntos[a], partida.letraObjetivo), (13, 'l'));
      expect(partida.turnoDe, b);
      expect([for (final j in partida.palabras) (j.jugador, j.palabra, j.puntos)],
          [(a, 'lupita', 6), (b, 'apple', 5), (a, 'español', 7)]);

      final repetida = partida.jugar('lupita', ahoraMs: partida.inicioTurnoMs!);
      expect((repetida as JugadaRechazada).motivo, MotivoRechazo.repetida);
    });

    test('JR-08: tras un rechazo se puede reintentar con el mismo reloj', () {
      final turno = elegir(iniciar());
      final rechazo = turno.jugar('zzz', ahoraMs: inicio + 1000);
      expect((rechazo as JugadaRechazada).motivo, MotivoRechazo.letraIncorrecta);
      expect(turno.jugar('${turno.letraObjetivo}aa', ahoraMs: inicio + 19999),
          isA<AccionAceptada>());
    });

    test('la semilla solo cambia si hizo falta la letra de respaldo (JR-07)',
        () {
      // Ninguna palabra empieza con z, así que "aaz" obliga a usar el respaldo.
      final turno = aceptada(iniciar(
              diccionario: DiccionarioEnMemoria([
        'aaz', ...palabrasCon('a', 'b', 6), ...palabrasCon('b', 'a', 6), //
      ])).elegirLetra('a', ahoraMs: inicio + 700));
      expect(jugar(turno, 'aab').semilla, same(turno.semilla));

      final siguiente = jugar(turno, 'aaz');
      expect(siguiente.semilla.ultimaEscrituraMs, turno.ultimaEscrituraMs);
      expect(siguiente.semilla.seq, turno.seq);
      expect(siguiente.letraObjetivo,
          letraDeRespaldo(siguiente.semilla, ['a', 'b']));
    });
  });

  group('vidas (JR-11, JR-12)', () {
    test('quien pierde una vida elige la letra que le toca al rival', () {
      final turno = elegir(iniciar());
      final vencida = turno.vencerTiempo(ahoraMs: inicio + 20000);
      expect(vencida.estado, EstadoPartida.eligiendoLetra);
      expect(vencida.vidas, {a: 2, b: 3});
      expect(vencida.eligeLetra, a);
      expect(vencida.turnoDe, b);
      expect(vencida.pickDeadlineMs, inicio + 28000);
      expect(vencida.semilla.ultimaEscrituraMs, turno.ultimaEscrituraMs);
      expect(vencida.semilla.seq, turno.seq);
    });

    test('las palabras usadas siguen usadas después de reiniciar la cadena', () {
      final turno = elegir(iniciar());
      final palabra = '${turno.letraObjetivo}${turno.letraObjetivo}'
          '${turno.letraObjetivo}';
      final vencida = jugar(turno, palabra);
      final reinicio =
          vencida.vencerTiempo(ahoraMs: vencida.deadlineMs!);
      expect(reinicio.palabras.single.palabra, palabra);
    });

    test('al llegar a 0 vidas gana el rival', () {
      var partida = elegir(iniciar());
      // Se turnan al perder: a, b, a, b, a.
      for (final esperadas in [
        {a: 2, b: 3}, {a: 2, b: 2}, {a: 1, b: 2}, {a: 1, b: 1}, //
      ]) {
        partida = perderVida(partida);
        expect(partida.estado, EstadoPartida.jugando);
        expect(partida.vidas, esperadas);
      }
      partida = perderVida(partida);
      expect(partida.estado, EstadoPartida.terminada);
      expect(partida.vidas, {a: 0, b: 1});
      expect(partida.desenlace!.ganador, b);
      expect(partida.desenlace!.motivo, MotivoFin.sinVidas);
      expect(partida.deadlineMs, isNull);
    });
  });

  group('rendición (JR-12, RF-10)', () {
    final eleccion =
        iniciar(configuracion: ConfiguracionPartida.dosPersonas);
    final turno = elegir(eleccion);
    final transicion = jugar(turno, '${turno.letraObjetivo}aa');
    for (final (nombre, partida) in [
      ('durante la elección de letra', eleccion),
      ('durante un turno', turno),
      ('durante la transición', transicion),
    ]) {
      test('$nombre gana el rival, sea o no el turno de quien se rinde', () {
        for (final quien in Jugador.values) {
          final fin =
              partida.rendirse(quien, ahoraMs: partida.ultimaEscrituraMs);
          expect(fin.estado, EstadoPartida.terminada);
          expect(fin.desenlace!.ganador, quien.rival);
          expect(fin.desenlace!.motivo, MotivoFin.rendicion);
          expect(fin.vidas, {a: 3, b: 3});
        }
      });
    }
  });

  group('final por puntos (JR-14)', () {
    test('termina en la palabra 60, no antes', () {
      final casi = jugarVarias(elegir(iniciar()), 59);
      expect(casi.estado, EstadoPartida.jugando);
      final fin = jugarAlgo(casi);
      expect(fin.estado, EstadoPartida.terminada);
      expect(fin.palabras, hasLength(60));
      expect(fin.desenlace!.motivo, MotivoFin.limiteDePalabras);
      // Todas valen 3 puntos y nadie perdió vidas.
      expect(fin.puntos, {a: 90, b: 90});
      expect(fin.desenlace!.ganador, isNull);
    });

    test('gana quien tenga más puntos, aunque tenga menos vidas', () {
      final diccionario = DiccionarioEnMemoria([
        'aaaaab', ...palabrasCon('a', 'b', 6), ...palabrasCon('b', 'a', 6), //
      ]);
      const configuracion = ConfiguracionPartida(limiteDePalabras: 2);
      // a pierde una vida y elige; le toca a b.
      final reinicio = aceptada(iniciar(
              diccionario: diccionario, configuracion: configuracion)
          .elegirLetra('b', ahoraMs: inicio)).vencerTiempo(
        ahoraMs: inicio + 20000,
      );
      final turnoDeB =
          aceptada(reinicio.elegirLetra('b', ahoraMs: inicio + 20000));
      final fin = jugar(jugar(turnoDeB, 'baa'), 'aaaaab');
      expect(fin.vidas, {a: 2, b: 3});
      expect(fin.puntos, {a: 6, b: 3});
      expect(fin.desenlace!.ganador, a);
    });

    test('con empate en puntos gana quien tenga más vidas', () {
      const configuracion = ConfiguracionPartida(limiteDePalabras: 2);
      final partida = perderVida(elegir(iniciar(configuracion: configuracion)));
      final fin = jugarVarias(partida, 2);
      expect(fin.puntos, {a: 3, b: 3});
      expect(fin.desenlace!.ganador, b);
    });

    test('sin letras viables termina por puntos', () {
      final turno = elegir(iniciar(
          diccionario: DiccionarioEnMemoria(palabrasCon('a', 'b', 5))));
      final fin = jugar(turno, 'aab');
      expect(fin.desenlace!.motivo, MotivoFin.sinLetrasViables);
      expect(fin.desenlace!.ganador, a);
      expect(fin.palabras, hasLength(1));
    });

    test('un diccionario sin letras viables termina en empate al iniciar', () {
      final partida = iniciar(diccionario: DiccionarioEnMemoria(['sol']));
      expect(partida.estado, EstadoPartida.terminada);
      expect(partida.desenlace!.motivo, MotivoFin.sinLetrasViables);
      expect(partida.desenlace!.ganador, isNull);
    });
  });

  group('estado (sección 3.4, JR-17)', () {
    test('cada cambio sube seq en 1 y guarda la hora', () {
      final eleccion = iniciar();
      expect(eleccion.seq, 1);
      final turno = aceptada(eleccion
          .elegirLetra(eleccion.opciones.first, ahoraMs: inicio + 10));
      expect((turno.seq, turno.ultimaEscrituraMs), (2, inicio + 10));
      final jugada = aceptada(
          turno.jugar('${turno.letraObjetivo}aa', ahoraMs: inicio + 20));
      expect((jugada.seq, jugada.ultimaEscrituraMs), (3, inicio + 20));
      final vencida = jugada.vencerTiempo(ahoraMs: jugada.deadlineMs!);
      expect((vencida.seq, vencida.ultimaEscrituraMs), (4, jugada.deadlineMs));
      expect(vencida.rendirse(a, ahoraMs: vencida.ultimaEscrituraMs).seq, 5);
    });

    test('una acción no modifica el estado anterior', () {
      final turno = elegir(iniciar());
      jugarAlgo(turno);
      expect(turno.palabras, isEmpty);
      expect(turno.puntos, {a: 0, b: 0});
      expect(() => turno.vidas[a] = 9, throwsUnsupportedError);
      expect(() => turno.palabras.clear(), throwsUnsupportedError);
    });

    test('rechaza acciones que el estado no permite', () {
      final eleccion = iniciar();
      final turno = elegir(eleccion);
      final fin = turno.rendirse(a, ahoraMs: inicio);
      expect(() => eleccion.jugar('aaa', ahoraMs: inicio), throwsStateError);
      expect(() => turno.elegirLetra('a', ahoraMs: inicio), throwsStateError);
      expect(() => fin.jugar('aaa', ahoraMs: inicio), throwsStateError);
      expect(() => fin.elegirLetra('a', ahoraMs: inicio), throwsStateError);
      expect(() => fin.vencerTiempo(ahoraMs: inicio), throwsStateError);
      expect(() => fin.rendirse(b, ahoraMs: inicio), throwsStateError);
    });

    test('rechaza una hora anterior al último cambio', () {
      final turno = elegir(iniciar());
      expect(() => turno.jugar('aaa', ahoraMs: inicio - 1), throwsArgumentError);
      expect(() => turno.vencerTiempo(ahoraMs: inicio - 1), throwsArgumentError);
      expect(() => turno.rendirse(a, ahoraMs: inicio - 1), throwsArgumentError);
    });
  });

  test('200 partidas simuladas terminan y cumplen las reglas en cada paso', () {
    final motivos = <MotivoFin>{};
    for (var numero = 0; numero < 200; numero++) {
      final azar = Mulberry32(numero);
      // De nunca a casi la mitad de los turnos perdidos por tiempo.
      final porcentajeDeFallos = numero % 5 * 12;
      var partida = iniciar(
          primerTurno: Jugador.values[numero % 2],
          configuracion: ConfiguracionPartida.dosPersonas);
      while (partida.estado != EstadoPartida.terminada) {
        final anterior = partida;
        final falla = azar.siguiente() % 100 < porcentajeDeFallos;
        if (anterior.estado == EstadoPartida.eligiendoLetra) {
          final opciones = anterior.opciones;
          partida = falla
              ? anterior.vencerTiempo(ahoraMs: anterior.pickDeadlineMs!)
              : aceptada(anterior.elegirLetra(
                  opciones[azar.siguiente() % opciones.length],
                  ahoraMs: anterior.ultimaEscrituraMs + azar.siguiente() % 8000));
          expect(partida.turnoDe, anterior.turnoDe);
        } else if (falla) {
          partida = anterior.vencerTiempo(ahoraMs: anterior.deadlineMs!);
          expect(partida.vidas[anterior.turnoDe],
              anterior.vidas[anterior.turnoDe]! - 1);
        } else {
          partida = jugarAlgo(anterior);
          expect(partida.palabras.last.jugador, anterior.turnoDe);
        }
        expect(partida.seq, anterior.seq + 1);
        for (final jugador in Jugador.values) {
          expect(
              partida.puntos[jugador],
              partida.palabras
                  .where((jugada) => jugada.jugador == jugador)
                  .fold(0, (suma, jugada) => suma + jugada.palabra.length));
        }
      }
      expect({for (final j in partida.palabras) j.palabra},
          hasLength(partida.palabras.length));
      expect(partida.palabras.length, lessThanOrEqualTo(60));
      expect(partida.desenlace!.motivo == MotivoFin.sinVidas,
          partida.vidas.containsValue(0));
      motivos.add(partida.desenlace!.motivo);
    }
    expect(motivos, {MotivoFin.sinVidas, MotivoFin.limiteDePalabras});
  });
}
