import 'package:motor/motor.dart';
import 'package:test/test.dart';

import 'apoyo/diccionario_en_memoria.dart';

/// JR-09 a JR-14 y RF-10: partida local.
void main() {
  const inicio = 1767000000000;
  const a = Jugador.a;
  const b = Jugador.b;

  /// [cantidad] palabras inventadas de 3 letras: [primera], otra y [ultima].
  List<String> palabrasCon(String primera, String ultima, int cantidad) =>
      [for (var i = 0; i < cantidad; i++) '$primera${alfabeto[i]}$ultima'];

  /// Todas las palabras de 4 letras con a, b, c, d, e y f: hay 36 con cada inicio
  /// de 2 letras, y 6 con cada uno de 3. También las de 3 letras con cualquiera
  /// en medio.
  const extremos = ['a', 'b', 'c', 'd', 'e', 'f'];
  final deCuatro = [
    for (final primera in extremos)
      for (final segunda in extremos)
        for (final tercera in extremos)
          for (final ultima in extremos) '$primera$segunda$tercera$ultima',
  ];
  final amplio = DiccionarioEnMemoria([
    ...deCuatro,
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
        comunes: diccionario ?? amplio,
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
      aceptada(partida.jugar(palabra, ahoraMs: partida.ultimaEscrituraMs));

  /// Juega cualquier palabra válida que no se haya usado.
  Partida jugarAlgo(Partida partida) {
    final usadas = {for (final jugada in partida.palabras) jugada.palabra};
    return jugar(
        partida,
        deCuatro.firstWhere((palabra) =>
            palabra.startsWith(partida.inicioObjetivo!) &&
            !usadas.contains(palabra)));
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
      expect(partida.inicioObjetivo, isNull);
      expect(partida.vidas, {a: 3, b: 3});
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
      expect(turno.inicioObjetivo, elegida);
      expect(turno.ultimaEscrituraMs, inicio + 5000);
      expect(turno.deadlineMs, inicio + 20000);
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
      expect(turno.inicioObjetivo, partida.opciones.first);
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

  group('etapas (JR-09)', () {
    test('letras y segundos de cada palabra, por etapa', () {
      const configuracion = ConfiguracionPartida();
      for (final (numero, etapa, letras, segundos) in [
        (1, 0, 1, 15), (10, 0, 1, 15), //
        (11, 1, 2, 15), (20, 1, 2, 15),
        (21, 2, 2, 12), (30, 2, 2, 12),
        (31, 3, 3, 12), (35, 3, 3, 12), (36, 3, 3, 11), (41, 3, 3, 10),
        (46, 3, 3, 9), (50, 3, 3, 9), (51, 3, 3, 8), (56, 3, 3, 8),
        (500, 3, 3, 8),
      ]) {
        // Al jugar la palabra N ya hay N - 1 aceptadas.
        final aceptadas = numero - 1;
        expect(configuracion.indiceDeEtapa(aceptadas), etapa,
            reason: 'palabra $numero');
        expect(configuracion.etapa(aceptadas).letras, letras,
            reason: 'palabra $numero');
        expect(configuracion.tiempoDeTurno(aceptadas).inSeconds, segundos,
            reason: 'palabra $numero');
      }
    });

    int segundos(Partida partida) =>
        (partida.deadlineMs! - partida.ultimaEscrituraMs) ~/ 1000;

    test('cuenta las palabras de los dos jugadores', () {
      final diecinueve = jugarVarias(elegir(iniciar()), 19);
      expect(segundos(diecinueve), 15);
      expect(segundos(jugarAlgo(diecinueve)), 12);
    });

    test('perder una vida no baja de etapa', () {
      final partida = perderVida(jugarVarias(elegir(iniciar()), 20));
      expect(partida.vidas.values, contains(2));
      expect(segundos(partida), 12);
    });
  });

  group('letras que se piden (JR-06, JR-07)', () {
    test('1 letra hasta la palabra 10 y 2 desde la 11', () {
      var partida = elegir(iniciar());
      for (var numero = 1; numero <= 30; numero++) {
        expect(partida.inicioObjetivo, hasLength(numero <= 10 ? 1 : 2),
            reason: 'palabra $numero');
        final palabra = partida.palabras.lastOrNull?.palabra;
        if (palabra != null) {
          expect(palabra, endsWith(partida.inicioObjetivo!));
        }
        partida = jugarAlgo(partida);
      }
    });

    test('después de perder una vida se responde con la letra elegida', () {
      final partida = perderVida(jugarVarias(elegir(iniciar()), 14));
      expect(partida.inicioObjetivo, hasLength(1));
      expect(jugarAlgo(partida).inicioObjetivo, hasLength(2));
    });

    test('3 letras desde la 31, si hay 15 palabras con ellas', () {
      final partida = jugarVarias(elegir(iniciar()), 30);
      expect(partida.configuracion.etapa(30).letras, 3);
      // Con cada inicio de 3 letras hay 7 palabras como máximo.
      expect(partida.inicioObjetivo, hasLength(2));
      final palabras =
          DiccionarioEnMemoria(['aaa', for (final l in alfabeto) 'aaa$l']);
      Partida larga(ConjuntoDePalabras comunes) => Partida.iniciar(
            diccionario: palabras,
            comunes: comunes,
            primerTurno: a,
            ahoraMs: inicio,
            configuracion: const ConfiguracionPartida(etapas: [
              Etapa(desde: 1, letras: 3, tiempo: Duration(seconds: 12)),
            ]),
          );
      expect(jugar(elegir(larga(palabras)), 'aaa').inicioObjetivo, 'aaa');
      // Si no son comunes, no cuentan (JR-07).
      expect(
          jugar(elegir(larga(DiccionarioEnMemoria([]))), 'aaa').inicioObjetivo,
          'a');
    });
  });

  group('límite del turno (JR-10)', () {
    for (final (margen, corte) in [(0, 15000), (1000, 16000)]) {
      test('con margen de $margen ms, nunca valen las dos acciones ni ninguna',
          () {
        final turno = elegir(iniciar(
            configuracion:
                ConfiguracionPartida(margen: Duration(milliseconds: margen))));
        final palabra = '${turno.inicioObjetivo}aa';
        // El margen no cambia lo que muestra la cuenta en pantalla.
        expect(turno.deadlineMs, inicio + 15000);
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

    test('la partida local contra el bot no tiene margen', () {
      expect(ConfiguracionPartida.contraBot.margen, Duration.zero);
    });
  });

  group('jugadas (JR-04 a JR-08)', () {
    test('ejemplo de la sección 3.2', () {
      final diccionario = DiccionarioEnMemoria([
        'Lupita', 'apple', 'español', //
        for (final letra in ['a', 'e', 'l']) ...palabrasCon(letra, 'l', 6),
      ]);
      final eleccion = iniciar(diccionario: diccionario);
      var partida =
          aceptada(eleccion.elegirLetra('l', ahoraMs: inicio));
      partida = jugar(partida, 'Lupita');
      expect(partida.inicioObjetivo, 'a');
      partida = jugar(partida, 'apple');
      expect(partida.inicioObjetivo, 'e');
      partida = jugar(partida, 'español');
      expect(partida.inicioObjetivo, 'l');
      expect(partida.turnoDe, b);
      expect([for (final j in partida.palabras) (j.jugador, j.palabra)],
          [(a, 'lupita'), (b, 'apple'), (a, 'español')]);

      final repetida = partida.jugar('lupita', ahoraMs: partida.ultimaEscrituraMs);
      expect((repetida as JugadaRechazada).motivo, MotivoRechazo.repetida);
    });

    test('JR-08: tras un rechazo se puede reintentar con el mismo reloj', () {
      final turno = elegir(iniciar());
      final rechazo = turno.jugar('zzz', ahoraMs: inicio + 1000);
      expect((rechazo as JugadaRechazada).motivo, MotivoRechazo.inicioIncorrecto);
      expect(turno.jugar('${turno.inicioObjetivo}aa', ahoraMs: inicio + 14999),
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
      expect(siguiente.inicioObjetivo,
          letraDeRespaldo(siguiente.semilla, ['a', 'b']));
    });
  });

  group('vidas (JR-11, JR-12)', () {
    test('quien pierde una vida elige la letra que le toca al rival', () {
      final turno = elegir(iniciar());
      final vencida = turno.vencerTiempo(ahoraMs: inicio + 15000);
      expect(vencida.estado, EstadoPartida.eligiendoLetra);
      expect(vencida.vidas, {a: 2, b: 3});
      expect(vencida.eligeLetra, a);
      expect(vencida.turnoDe, b);
      expect(vencida.pickDeadlineMs, inicio + 23000);
      expect(vencida.semilla.ultimaEscrituraMs, turno.ultimaEscrituraMs);
      expect(vencida.semilla.seq, turno.seq);
    });

    test('las palabras usadas siguen usadas después de reiniciar la cadena', () {
      final turno = elegir(iniciar());
      final palabra = '${turno.inicioObjetivo}${turno.inicioObjetivo}'
          '${turno.inicioObjetivo}';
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
    final eleccion = iniciar();
    final turno = elegir(eleccion);
    for (final (nombre, partida) in [
      ('durante la elección de letra', eleccion),
      ('durante un turno', turno),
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

  group('final sin letras viables (JR-14)', () {
    test('no hay límite de palabras', () {
      final partida = jugarVarias(elegir(iniciar()), 200);
      expect(partida.estado, EstadoPartida.jugando);
      expect(partida.palabras, hasLength(200));
    });

    test('con las mismas vidas es empate', () {
      final turno = elegir(iniciar(
          diccionario: DiccionarioEnMemoria(['ab'])));
      final fin = jugar(turno, 'ab');
      expect(fin.estado, EstadoPartida.terminada);
      expect(fin.desenlace!.motivo, MotivoFin.sinLetrasViables);
      expect(fin.desenlace!.ganador, isNull);
      expect(fin.palabras, hasLength(1));
    });

    test('gana quien tenga más vidas, aunque el rival jugara la última', () {
      final partida = perderVida(elegir(iniciar(
          diccionario: DiccionarioEnMemoria(['ab']))));
      expect(partida.vidas, {a: 2, b: 3});
      final fin = jugar(partida, 'ab');
      expect(fin.palabras.single.jugador, b);
      expect(fin.desenlace!.motivo, MotivoFin.sinLetrasViables);
      expect(fin.desenlace!.ganador, b);
    });

    test('un diccionario sin letras viables termina en empate al iniciar', () {
      final partida = iniciar(diccionario: DiccionarioEnMemoria([]));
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
          turno.jugar('${turno.inicioObjetivo}aa', ahoraMs: inicio + 20));
      expect((jugada.seq, jugada.ultimaEscrituraMs), (3, inicio + 20));
      final vencida = jugada.vencerTiempo(ahoraMs: jugada.deadlineMs!);
      expect((vencida.seq, vencida.ultimaEscrituraMs), (4, jugada.deadlineMs));
      expect(vencida.rendirse(a, ahoraMs: vencida.ultimaEscrituraMs).seq, 5);
    });

    test('una acción no modifica el estado anterior', () {
      final turno = elegir(iniciar());
      jugarAlgo(turno);
      expect(turno.palabras, isEmpty);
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
    for (var numero = 0; numero < 200; numero++) {
      final azar = Mulberry32(numero);
      // Del 6 % a casi la mitad de los turnos perdidos por tiempo.
      final porcentajeDeFallos = 6 + numero % 5 * 10;
      var partida = iniciar(primerTurno: Jugador.values[numero % 2]);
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
      }
      expect({for (final j in partida.palabras) j.palabra},
          hasLength(partida.palabras.length));
      expect(partida.desenlace!.motivo, MotivoFin.sinVidas);
      expect(partida.vidas[partida.desenlace!.ganador!.rival], 0);
    }
  });
}
