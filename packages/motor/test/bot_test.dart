import 'dart:math';

import 'package:motor/motor.dart';
import 'package:test/test.dart';

/// JR-16, RF-14 y RF-34: el bot, con un diccionario pequeño escrito a mano (R-03).
void main() {
  const inicio = 1800000000000;
  const yo = Jugador.b;

  /// Rango 1, 2 y 3 de la lista común.
  const rangos = {
    'casa': 1, 'camino': 1, 'cocinero': 1, 'copa': 1, //
    'cuna': 2, 'cometa': 2, 'carretera': 2,
    'cobre': 3, 'cartel': 3, 'cantar': 3,
  };

  /// Las que solo están en el diccionario completo: el bot no las juega.
  const otras = [
    'cateto', 'cofia', 'cagar', 'comic', 'cinc', 'cinco', //
    'ala', 'alba', 'amor', 'arco', 'asno', 'aro', 'ave',
    'eco', 'era', 'eje', 'eso', 'este', 'ella',
    'oso', 'ola', 'ojo', 'oro', 'once', 'olmo', 'ocho', 'oca',
    'lado', 'luna', 'lento', 'libro', 'lomo',
    'rana', 'remo', 'rio',
  ];
  final comunes = ListaComun(codificarListaComun(rangos, version: 1));
  final diccionario = DiccionarioCompacto(
      codificarDiccionario([...rangos.keys, ...otras], version: 1));

  /// Siempre la misma etapa, sin fallos.
  ConfiguracionBot fija({double fallo = 0, int rango = 1, int candidatas = 1}) =>
      ConfiguracionBot(etapas: [
        EtapaBot(fallo: fallo, rango: rango, candidatas: candidatas),
      ]);

  Bot crear(ConfiguracionBot configuracion, {int semilla = 1}) => Bot(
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
          comunes: comunes,
          primerTurno: primerTurno,
          ahoraMs: inicio,
          configuracion: configuracion);

  /// Una partida en la que al bot le toca responder con c.
  Partida turnoConC(
      {ConfiguracionPartida configuracion = ConfiguracionPartida.contraBot}) {
    for (var ms = 0;; ms++) {
      final partida = Partida.iniciar(
          diccionario: diccionario,
          comunes: comunes,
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
  Map<String, int> jugadas(ConfiguracionBot configuracion, Partida partida,
      {int veces = 400}) {
    final bot = crear(configuracion);
    final cuenta = <String, int>{};
    for (var i = 0; i < veces; i++) {
      final decision = bot.decidir(partida, yo: yo) as BotJuega;
      cuenta.update(decision.palabra, (n) => n + 1, ifAbsent: () => 1);
    }
    return cuenta;
  }

  group('palabra', () {
    test('sin buscar finales difíciles juega cualquiera de su rango', () {
      final cuenta = jugadas(fija(rango: 2), turnoConC(), veces: 900);
      expect(cuenta.keys.toSet(), {'cuna', 'cometa', 'carretera'});
      expect(cuenta.values, everyElement(inInclusiveRange(230, 370)));
    });

    test('con finales difíciles deja el inicio con menos palabras', () {
      // Quedan 6 con e (cobre), 5 con l (cartel) y 3 con r (cantar).
      expect(jugadas(fija(rango: 3, candidatas: 3), turnoConC()).keys,
          ['cantar']);
    });

    test('mira las letras que se pedirán en la palabra siguiente', () {
      // Desde la palabra 2 se piden 2 letras: quedan 3 con ta y 2 con ma, pero
      // muchas más con a.
      final palabras = [
        'cata', 'cama', 'tapa', 'taco', 'tala', 'mapa', 'mago', //
        for (final l in alfabeto) 'a$l',
      ];
      final d = DiccionarioCompacto(codificarDiccionario(palabras, version: 1));
      // En su rango, el bot solo tiene cata y cama.
      final lista = ListaComun(codificarListaComun({
        for (final p in palabras)
          if (p.length > 2) p: p.startsWith('c') ? 1 : 2,
      }, version: 1));
      const configuracion = ConfiguracionPartida(etapas: [
        Etapa(desde: 1, letras: 1, tiempo: Duration(seconds: 15)),
        Etapa(desde: 2, letras: 2, tiempo: Duration(seconds: 15)),
      ], minimoConVariasLetras: 2);
      var ms = inicio;
      Partida partida;
      do {
        partida = Partida.iniciar(
            diccionario: d,
            comunes: lista,
            primerTurno: yo,
            ahoraMs: ms++,
            configuracion: configuracion);
      } while (!partida.opciones.contains('c'));
      partida = aceptada(partida.elegirLetra('c', ahoraMs: ms));
      final bot = Bot(
          comunes: lista,
          diccionario: d,
          configuracion: fija(candidatas: 2),
          azar: Random(1));
      for (var i = 0; i < 20; i++) {
        expect((bot.decidir(partida, yo: yo) as BotJuega).palabra, 'cama');
      }
      expect(aceptada(partida.jugar('cama', ahoraMs: ms)).inicioObjetivo, 'ma');
    });

    test('responde con todas las letras que se piden', () {
      final partida = aceptada(turnoConC(
          configuracion: const ConfiguracionPartida(etapas: [
        Etapa(desde: 1, letras: 2, tiempo: Duration(seconds: 15)),
      ], minimoConVariasLetras: 1))
          .jugar('cinco', ahoraMs: inicio + 5000));
      expect(partida.inicioObjetivo, 'co');
      final bot = crear(fija());
      expect({
        for (var i = 0; i < 200; i++)
          (bot.decidir(partida, yo: yo.rival) as BotJuega).palabra,
      }, {'cocinero', 'copa'});
    });

    test('los empates se resuelven al azar', () {
      final comunesConEmpate = ListaComun(codificarListaComun(
          {'casa': 3, 'carretera': 3, 'cuna': 3}, version: 1));
      final bot = Bot(
          comunes: comunesConEmpate,
          diccionario: diccionario,
          configuracion: fija(rango: 3, candidatas: 3),
          azar: Random(3));
      expect({
        for (var i = 0; i < 60; i++)
          (bot.decidir(turnoConC(), yo: yo) as BotJuega).palabra,
      }, {'casa', 'carretera', 'cuna'});
    });

    test('acepta la palabra que deja la partida sin letras viables', () {
      // Hay 10 palabras con c y ninguna otra letra: al usar una, no alcanzan.
      final pequeno = DiccionarioCompacto(
          codificarDiccionario(rangos.keys, version: 1));
      final partida = aceptada(Partida.iniciar(
              diccionario: pequeno,
              comunes: comunes,
              primerTurno: yo,
              ahoraMs: inicio,
              configuracion: const ConfiguracionPartida(umbralViable: 10))
          .elegirLetra('c', ahoraMs: inicio));
      final decision = Bot(
              comunes: comunes,
              diccionario: pequeno,
              configuracion: fija(rango: 3, candidatas: 3))
          .decidir(partida, yo: yo) as BotJuega;
      final fin =
          aceptada(partida.jugar(decision.palabra, ahoraMs: inicio + 2000));
      expect(fin.desenlace!.motivo, MotivoFin.sinLetrasViables);
    });

    test('agota su rango y los otros, del más frecuente al menos, y no responde',
        () {
      // Todas empiezan y terminan con c, así que la letra nunca cambia.
      const comunesConC = {
        'comic': 1, 'cinc': 1, 'civic': 2, 'critic': 2, 'cubic': 3, 'clic': 3, //
      };
      // Solo las juega la persona: están en el diccionario completo.
      final deLaPersona = [for (final l in alfabeto.take(12)) 'c${l}c'];
      final conC = DiccionarioCompacto(codificarDiccionario(
          [...comunesConC.keys, ...deLaPersona],
          version: 1));
      final bot = Bot(
          comunes: ListaComun(codificarListaComun(comunesConC, version: 1)),
          diccionario: conC,
          configuracion: fija(rango: 2),
          azar: Random(1));
      var partida = Partida.iniciar(
          diccionario: conC,
          comunes: conC,
          primerTurno: yo,
          ahoraMs: inicio,
          configuracion: const ConfiguracionPartida(umbralViable: 1));
      partida = aceptada(partida.elegirLetra('c', ahoraMs: inicio));

      final delBot = <String>[];
      for (final palabra in deLaPersona.take(6)) {
        final decision = bot.decidir(partida, yo: yo) as BotJuega;
        delBot.add(decision.palabra);
        partida = aceptada(partida.jugar(decision.palabra, ahoraMs: inicio));
        partida = aceptada(partida.jugar(palabra, ahoraMs: inicio));
      }
      expect([for (final p in delBot) comunesConC[p]], [2, 2, 1, 1, 3, 3]);
      // La c sigue siendo viable, pero al bot no le quedan palabras comunes.
      expect(partida.inicioObjetivo, 'c');
      expect(bot.decidir(partida, yo: yo), isA<BotSinRespuesta>());
    });
  });

  group('letra para el rival (JR-02)', () {
    final partida = nueva(yo.rival);
    int sinUsar(String letra) => palabrasSinUsar(letra, diccionario, {});
    Set<String> elegidas(ConfiguracionBot configuracion) {
      final bot = crear(configuracion);
      return {
        for (var i = 0; i < 200; i++)
          (bot.decidir(partida, yo: yo) as BotEligeLetra).letra,
      };
    }

    test('al principio da cualquiera de las 4', () {
      expect(partida.opciones, hasLength(4));
      expect(elegidas(fija()), partida.opciones.toSet());
    });

    test('si busca finales difíciles, da la que tiene menos palabras', () {
      expect(sinUsar(elegidas(fija(candidatas: 3)).single),
          partida.opciones.map(sinUsar).reduce(min));
    });

    test('tarda entre 2 s y 4.8 s', () {
      final bot = crear(fija());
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
      final bot = crear(fija());
      final partida = turnoConC(configuracion: configuracion);
      return [
        for (var i = 0; i < 2000; i++)
          (bot.decidir(partida, yo: yo) as BotJuega).espera.inMilliseconds,
      ];
    }

    ConfiguracionPartida turnoDe(int segundos) => ConfiguracionPartida(etapas: [
          Etapa(desde: 1, letras: 1, tiempo: Duration(seconds: segundos)),
        ]);

    test('entre 2 s y el 60 % del turno', () {
      final conQuince = esperas(ConfiguracionPartida.contraBot);
      expect(conQuince, everyElement(inInclusiveRange(2000, 9000)));
      expect(conQuince.reduce(max), greaterThan(8900));
      expect(esperas(turnoDe(8)), everyElement(inInclusiveRange(2000, 4800)));
    });

    test('en un turno muy corto el 60 % manda sobre los 2 s', () {
      expect(esperas(turnoDe(2)), everyElement(1200));
    });
  });

  group('etapas (JR-16, RF-34)', () {
    test('mejora en cada una: falla menos y, desde la palabra 21, busca finales',
        () {
      final etapas = const ConfiguracionBot().etapas;
      expect(etapas, hasLength(ConfiguracionPartida.contraBot.etapas.length));
      for (var i = 1; i < etapas.length; i++) {
        expect(etapas[i].fallo, lessThan(etapas[i - 1].fallo));
        expect(etapas[i].candidatas,
            greaterThanOrEqualTo(etapas[i - 1].candidatas));
      }
      for (final (i, etapa) in ConfiguracionPartida.contraBot.etapas.indexed) {
        expect(etapas[i].buscaFinalesDificiles, etapa.desde >= 21);
      }
    });

    int fallos(ConfiguracionBot configuracion, Partida partida) {
      final bot = crear(configuracion);
      return [
        for (var i = 0; i < 2000; i++)
          bot.decidir(partida, yo: partida.turnoDe),
      ].whereType<BotSinRespuesta>().length;
    }

    test('usa las tasas que recibe', () {
      expect(fallos(fija(), turnoConC()), 0);
      expect(fallos(fija(fallo: 0.25), turnoConC()), inInclusiveRange(430, 570));
      expect(fallos(fija(fallo: 1), turnoConC()), 2000);
    });

    test('usa la etapa que toca según las palabras jugadas', () {
      const configuracion = ConfiguracionBot(etapas: [
        EtapaBot(fallo: 1, rango: 1, candidatas: 1),
        EtapaBot(fallo: 0, rango: 1, candidatas: 1),
      ]);
      final primera = turnoConC(
          configuracion: const ConfiguracionPartida(etapas: [
        Etapa(desde: 1, letras: 1, tiempo: Duration(seconds: 15)),
        Etapa(desde: 2, letras: 1, tiempo: Duration(seconds: 15)),
        // Sin una etapa del bot para esta, vale la última.
        Etapa(desde: 3, letras: 1, tiempo: Duration(seconds: 15)),
      ]));
      expect(fallos(configuracion, primera), 2000);
      final segunda = aceptada(
          primera.jugar('comic', ahoraMs: primera.ultimaEscrituraMs));
      expect(fallos(configuracion, segunda), 0);
      final tercera =
          aceptada(segunda.jugar('cinc', ahoraMs: segunda.ultimaEscrituraMs));
      expect(fallos(configuracion, tercera), 0);
    });

    test('nunca falla al elegir letra', () {
      expect(crear(fija(fallo: 1)).decidir(nueva(yo.rival), yo: yo),
          isA<BotEligeLetra>());
    });
  });

  test('rechaza decidir cuando no le toca', () {
    final bot = crear(fija());
    expect(() => bot.decidir(nueva(yo), yo: yo), throwsStateError);
    expect(() => bot.decidir(turnoConC(), yo: yo.rival), throwsStateError);
    final terminada = nueva(yo).rendirse(yo.rival, ahoraMs: inicio);
    expect(() => bot.decidir(terminada, yo: yo), throwsStateError);
  });
}
