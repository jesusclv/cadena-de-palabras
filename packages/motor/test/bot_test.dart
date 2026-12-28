import 'dart:math';

import 'package:motor/motor.dart';
import 'package:test/test.dart';

/// JR-16 y RF-14: el bot, con un diccionario pequeño escrito a mano (R-03).
void main() {
  const inicio = 1800000000000;
  const yo = Jugador.b;

  /// Rango 1, 2 y 3 de la lista común.
  const rangos = {
    'casa': 1, 'camino': 1, 'cocinero': 1, 'copa': 1, //
    'cuna': 2, 'cometa': 2, 'carretera': 2,
    'cobre': 3, 'cartel': 3, 'cantar': 3,
  };

  /// Las que solo están en el diccionario completo, con su nivel.
  const otras = {
    'cateto': 90, 'cofia': 40, 'cagar': nivelReservado, //
    'ala': 9, 'alba': 9, 'amor': 9, 'arco': 9, 'asno': 9, 'aro': 9, 'ave': 9,
    'eco': 9, 'era': 9, 'eje': 9, 'eso': 9, 'este': 9, 'ella': 9,
    'oso': 9, 'ola': 9, 'ojo': 9, 'oro': 9, 'once': 9, 'olmo': 9, 'ocho': 9,
    'oca': 9,
    'lado': 9, 'luna': 9, 'lento': 9, 'libro': 9, 'lomo': 9,
    'rana': 9, 'remo': 9, 'rio': 9,
  };
  final comunes = ListaComun(codificarListaComun(rangos, version: 1));
  final diccionario = DiccionarioCompacto(codificarDiccionario(
      {for (final p in rangos.keys) p: 100, ...otras},
      version: 1));
  const nuncaFalla =
      ConfiguracionBot(falloConTurnoLargo: 0, falloConTurnoCorto: 0);

  Bot crear(NivelBot nivel,
          {int semilla = 1, ConfiguracionBot configuracion = nuncaFalla}) =>
      Bot(
          nivel: nivel,
          comunes: comunes,
          diccionario: diccionario,
          configuracion: configuracion,
          azar: Random(semilla));

  Partida aceptada(ResultadoAccion r) => (r as AccionAceptada).partida;

  /// Una partida que espera la elección de letra. Si [primerTurno] es la
  /// persona, elige el bot.
  Partida nueva(Jugador primerTurno,
          {ConfiguracionPartida configuracion =
              ConfiguracionPartida.contraBot}) =>
      Partida.iniciar(
          diccionario: diccionario,
          primerTurno: primerTurno,
          ahoraMs: inicio,
          configuracion: configuracion);

  /// Una partida en la que al bot le toca responder con c.
  Partida turnoConC(
      {ConfiguracionPartida configuracion = ConfiguracionPartida.contraBot}) {
    for (var ms = 0;; ms++) {
      final partida = Partida.iniciar(
          diccionario: diccionario,
          primerTurno: yo,
          ahoraMs: inicio + ms,
          configuracion: configuracion);
      if (partida.opciones.contains('c')) {
        return aceptada(
            partida.elegirLetra('c', ahoraMs: partida.ultimaEscrituraMs));
      }
    }
  }

  /// Todas las palabras que juega un bot al repetir el mismo turno.
  Map<String, int> jugadas(NivelBot nivel, Partida partida, {int veces = 400}) {
    final bot = crear(nivel);
    final cuenta = <String, int>{};
    for (var i = 0; i < veces; i++) {
      final decision = bot.decidir(partida, yo: yo) as BotJuega;
      cuenta.update(decision.palabra, (n) => n + 1, ifAbsent: () => 1);
    }
    return cuenta;
  }

  group('palabra', () {
    test('fácil juega la más corta de 3 de su rango', () {
      // De 4 palabras salen 3: siempre entra alguna de las dos de 4 letras.
      expect(jugadas(NivelBot.facil, turnoConC()).keys.toSet(),
          {'casa', 'copa'});
    });

    test('medio juega cualquiera de su rango, sin preferencia', () {
      final cuenta = jugadas(NivelBot.medio, turnoConC(), veces: 900);
      expect(cuenta.keys.toSet(), {'cuna', 'cometa', 'carretera'});
      expect(cuenta.values, everyElement(inInclusiveRange(230, 370)));
    });

    test('difícil deja la letra con menos palabras sin usar', () {
      // Quedan 6 con e (cobre), 5 con l (cartel) y solo 3 con r (cantar), que
      // no es viable: la partida la cambiará por otra letra (JR-07).
      final partida = turnoConC();
      final elegidas = jugadas(NivelBot.dificil, partida, veces: 50).keys;
      int quedan(String p) {
        final despues = aceptada(
            partida.jugar(p, ahoraMs: partida.inicioTurnoMs! + 2000));
        return palabrasSinUsar(despues.letraObjetivo!, diccionario, {p});
      }

      expect(quedan('cartel'), 5);
      expect(quedan('cantar'), greaterThanOrEqualTo(5),
          reason: 'cuenta la letra de respaldo, no las 3 de la r');
      final minimo = ['cobre', 'cartel', 'cantar'].map(quedan).reduce(min);
      expect(minimo, lessThan(quedan('cobre')));
      expect(elegidas.map(quedan), everyElement(minimo));
    });

    test('difícil desempata con la más larga', () {
      final comunesConEmpate = ListaComun(codificarListaComun(
          {'casa': 3, 'carretera': 3, 'cuna': 3}, version: 1));
      final bot = Bot(
          nivel: NivelBot.dificil,
          comunes: comunesConEmpate,
          diccionario: diccionario,
          configuracion: nuncaFalla,
          azar: Random(3));
      for (var i = 0; i < 20; i++) {
        final decision = bot.decidir(turnoConC(), yo: yo) as BotJuega;
        expect(decision.palabra, 'carretera');
      }
    });

    test('difícil juega la más larga si con ella termina la partida (JR-14)',
        () {
      final partida = turnoConC(
          configuracion: const ConfiguracionPartida(limiteDePalabras: 1));
      expect(jugadas(NivelBot.dificil, partida, veces: 30).keys.toSet(),
          {'cartel', 'cantar'});
    });

    test('difícil acepta la palabra que deja la partida sin letras viables',
        () {
      // Hay 10 palabras con c y ninguna otra letra: al usar una, no alcanzan.
      final pequeno = DiccionarioCompacto(codificarDiccionario(
          {for (final p in rangos.keys) p: 100}, version: 1));
      final partida = aceptada(Partida.iniciar(
              diccionario: pequeno,
              primerTurno: yo,
              ahoraMs: inicio,
              configuracion: const ConfiguracionPartida(umbralViable: 10))
          .elegirLetra('c', ahoraMs: inicio));
      final decision = Bot(
              nivel: NivelBot.dificil,
              comunes: comunes,
              diccionario: pequeno,
              configuracion: nuncaFalla)
          .decidir(partida, yo: yo) as BotJuega;
      final fin =
          aceptada(partida.jugar(decision.palabra, ahoraMs: inicio + 2000));
      expect(fin.desenlace!.motivo, MotivoFin.sinLetrasViables);
    });

    test('agota su rango, los otros del más frecuente al menos y el respaldo',
        () {
      // Todas empiezan y terminan con c, así que la letra nunca cambia.
      const comunesConC = {
        'comic': 1, 'cinc': 1, 'civic': 2, 'critic': 2, 'cubic': 3, 'clic': 3, //
      };
      // La persona solo juega reservadas, que el bot nunca toca (3.3).
      final reservadas = [for (final l in alfabeto.take(12)) 'c${l}c'];
      final conC = DiccionarioCompacto(codificarDiccionario({
        for (final p in comunesConC.keys) p: 100,
        'cosmic': 90,
        'classic': 40,
        for (final p in reservadas) p: nivelReservado,
      }, version: 1));
      final bot = Bot(
          nivel: NivelBot.medio,
          comunes: ListaComun(codificarListaComun(comunesConC, version: 1)),
          diccionario: conC,
          configuracion: nuncaFalla,
          azar: Random(1));
      var partida = Partida.iniciar(
          diccionario: conC,
          primerTurno: yo,
          ahoraMs: inicio,
          configuracion: const ConfiguracionPartida(umbralViable: 1));
      partida = aceptada(partida.elegirLetra('c', ahoraMs: inicio));

      final delBot = <String>[];
      for (final reservada in reservadas.take(8)) {
        final decision = bot.decidir(partida, yo: yo) as BotJuega;
        delBot.add(decision.palabra);
        partida = aceptada(partida.jugar(decision.palabra, ahoraMs: inicio));
        partida = aceptada(partida.jugar(reservada, ahoraMs: inicio));
      }
      expect([for (final p in delBot.take(6)) comunesConC[p]],
          [2, 2, 1, 1, 3, 3]);
      expect(delBot.skip(6), ['cosmic', 'classic']);
      // Solo quedan reservadas: el bot prefiere no responder.
      expect(bot.decidir(partida, yo: yo), isA<BotSinRespuesta>());
    });
  });

  group('letra para el rival (JR-02)', () {
    final partida = nueva(yo.rival);
    int sinUsar(String letra) => palabrasSinUsar(letra, diccionario, {});
    Set<String> elegidas(NivelBot nivel) {
      final bot = crear(nivel);
      return {
        for (var i = 0; i < 200; i++)
          (bot.decidir(partida, yo: yo) as BotEligeLetra).letra,
      };
    }

    test('fácil da la que tiene más palabras', () {
      expect(sinUsar(elegidas(NivelBot.facil).single),
          partida.opciones.map(sinUsar).reduce(max));
    });

    test('medio da cualquiera de las 4', () {
      expect(partida.opciones, hasLength(4));
      expect(elegidas(NivelBot.medio), partida.opciones.toSet());
    });

    test('difícil da la que tiene menos', () {
      expect(sinUsar(elegidas(NivelBot.dificil).single),
          partida.opciones.map(sinUsar).reduce(min));
    });

    test('tarda entre 2 s y 4.8 s', () {
      final bot = crear(NivelBot.medio);
      final esperas = [
        for (var i = 0; i < 2000; i++)
          (bot.decidir(partida, yo: yo) as BotEligeLetra).espera.inMilliseconds,
      ];
      expect(esperas, everyElement(inInclusiveRange(2000, 4800)));
      expect(esperas.reduce(min), lessThan(2050));
      expect(esperas.reduce(max), greaterThan(4750));
    });
  });

  group('tiempo de respuesta (JR-16)', () {
    List<int> esperas(ConfiguracionPartida configuracion) {
      final bot = crear(NivelBot.facil);
      final partida = turnoConC(configuracion: configuracion);
      return [
        for (var i = 0; i < 2000; i++)
          (bot.decidir(partida, yo: yo) as BotJuega).espera.inMilliseconds,
      ];
    }

    test('entre 2 s y el 60 % del turno', () {
      final conVeinte = esperas(ConfiguracionPartida.contraBot);
      expect(conVeinte, everyElement(inInclusiveRange(2000, 12000)));
      expect(conVeinte.reduce(max), greaterThan(11900));
      final conOcho = esperas(
          const ConfiguracionPartida(tiempoInicial: Duration(seconds: 8)));
      expect(conOcho, everyElement(inInclusiveRange(2000, 4800)));
    });

    test('la transición no cuenta como tiempo del turno', () {
      expect(esperas(ConfiguracionPartida.dosPersonas),
          everyElement(inInclusiveRange(2000, 12000)));
    });

    test('en un turno muy corto el 60 % manda sobre los 2 s', () {
      expect(
          esperas(const ConfiguracionPartida(
              tiempoInicial: Duration(seconds: 2),
              tiempoMinimo: Duration(seconds: 2))),
          everyElement(1200));
    });
  });

  group('fallos (JR-09, RF-34)', () {
    test('la probabilidad crece conforme el turno se acorta', () {
      const c =
          ConfiguracionBot(falloConTurnoLargo: 0.1, falloConTurnoCorto: 0.4);
      double p(int segundos) => c.probabilidadDeFallo(
          Duration(seconds: segundos), ConfiguracionPartida.contraBot);
      expect(p(20), closeTo(0.1, 1e-9));
      expect(p(14), closeTo(0.25, 1e-9));
      expect(p(8), closeTo(0.4, 1e-9));
      // Fuera de los límites se queda en el extremo.
      expect(p(30), closeTo(0.1, 1e-9));
      expect(p(3), closeTo(0.4, 1e-9));
    });

    test('con un turno de duración fija usa la del turno largo', () {
      const c =
          ConfiguracionBot(falloConTurnoLargo: 0.1, falloConTurnoCorto: 0.4);
      const fija = ConfiguracionPartida(
          tiempoInicial: Duration(seconds: 15),
          tiempoMinimo: Duration(seconds: 15));
      expect(c.probabilidadDeFallo(const Duration(seconds: 15), fija), 0.1);
    });

    test('los valores iniciales bajan con el nivel y suben con la prisa', () {
      final valores = [
        for (final nivel in NivelBot.values)
          ConfiguracionBot.predeterminada(nivel),
      ];
      for (final c in valores) {
        expect(c.falloConTurnoCorto, greaterThan(c.falloConTurnoLargo));
      }
      for (var i = 1; i < valores.length; i++) {
        expect(valores[i].falloConTurnoLargo,
            lessThan(valores[i - 1].falloConTurnoLargo));
        expect(valores[i].falloConTurnoCorto,
            lessThan(valores[i - 1].falloConTurnoCorto));
      }
    });

    test('usa las tasas que recibe', () {
      int fallos(double tasa) {
        final bot = crear(NivelBot.facil,
            configuracion: ConfiguracionBot(
                falloConTurnoLargo: tasa, falloConTurnoCorto: 1));
        final partida = turnoConC();
        return [
          for (var i = 0; i < 2000; i++) bot.decidir(partida, yo: yo),
        ].whereType<BotSinRespuesta>().length;
      }

      expect(fallos(0), 0);
      expect(fallos(0.25), inInclusiveRange(430, 570));
      expect(fallos(1), 2000);
    });

    test('nunca falla al elegir letra', () {
      final bot = crear(NivelBot.facil,
          configuracion: const ConfiguracionBot(
              falloConTurnoLargo: 1, falloConTurnoCorto: 1));
      expect(bot.decidir(nueva(yo.rival), yo: yo), isA<BotEligeLetra>());
    });
  });

  test('sin configuración usa la de su nivel', () {
    final bot = Bot(
        nivel: NivelBot.medio, comunes: comunes, diccionario: diccionario);
    expect(bot.configuracion.falloConTurnoLargo,
        ConfiguracionBot.predeterminada(NivelBot.medio).falloConTurnoLargo);
  });

  test('rechaza decidir cuando no le toca', () {
    final bot = crear(NivelBot.facil);
    expect(() => bot.decidir(nueva(yo), yo: yo), throwsStateError);
    expect(() => bot.decidir(turnoConC(), yo: yo.rival), throwsStateError);
    final terminada = nueva(yo).rendirse(yo.rival, ahoraMs: inicio);
    expect(() => bot.decidir(terminada, yo: yo), throwsStateError);
  });
}
