import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:motor/motor.dart';
import 'package:preparar_diccionario/conjugacion.dart';
import 'package:preparar_diccionario/fuentes.dart';
import 'package:preparar_diccionario/lectores.dart';
import 'package:preparar_diccionario/preparacion.dart';
import 'package:test/test.dart';

/// RF-38: los archivos versionados en `assets/diccionario/`, no una muestra.
void main() {
  Uint8List leer(String nombre) =>
      File('../../assets/diccionario/$nombre').readAsBytesSync();
  Set<String> lista(String ruta) =>
      normalizarLista(leerLista(File(ruta).readAsStringSync()));

  final bytes = leer('diccionario.bin');
  final diccionario = DiccionarioCompacto(bytes);
  final comunes = ListaComun(leer('comunes.bin'));
  final palabras = diccionario.palabras.toList();

  test('la versión es la de fuentes.json (RF-26)', () {
    final version =
        RegistroDeFuentes.leer(File('fuentes.json')).versionDiccionario;
    expect(diccionario.version, version);
    expect(comunes.version, version);
  });

  test('cada palabra está normalizada y se puede jugar (JR-03, JR-04)', () {
    expect(palabras, hasLength(diccionario.cantidad));
    expect(
        palabras.where(
            (p) => normalizar(p) != p || p.length < longitudMinima),
        isEmpty);
  });

  test('no hay repetidas y la búsqueda encuentra todas (JR-05)', () {
    expect(palabras.toSet(), hasLength(palabras.length));
    expect(palabras.where((p) => !diccionario.contiene(p)), isEmpty);
  });

  test('la lista común tiene las palabras propias, también con ñ (JR-16)', () {
    final propias = lista('propias/comunes.txt');
    expect(comunes.palabras.toSet().containsAll(propias), isTrue);
    expect(comunes.palabrasCon('ñ', rango: rangosDeFrecuencia),
        containsAll(['ñandu', 'ñandus', 'ñoño', 'ñoña', 'ñame']));
  });

  test('la lista común es un subconjunto del diccionario (RF-38)', () {
    expect(comunes.palabras.where((p) => !diccionario.contiene(p)), isEmpty);
  });

  test('RNF-19: pasa los casos compartidos con TypeScript', () {
    final vectores =
        jsonDecode(File('../../test_vectors/diccionario.json').readAsStringSync())
            as Map<String, dynamic>;
    expect(diccionario.version, vectores['version']);
    expect(diccionario.cantidad, vectores['cantidad']);
    final porInicio = vectores['porInicio'] as Map<String, dynamic>;
    expect(porInicio.keys, containsAll(alfabeto));
    expect({for (final i in porInicio.keys) i: diccionario.contarPorInicio(i)},
        porInicio);
    final casos = vectores['palabras'] as Map<String, dynamic>;
    expect({for (final p in casos.keys) p: diccionario.contiene(p)}, casos);
  });

  test('acepta los nombres obligatorios', () {
    for (final nombre in ['Lupita', 'Guadalupe', 'Itzel', 'Xóchitl', 'Ximena']) {
      expect(diccionario.contiene(normalizar(nombre)!), isTrue, reason: nombre);
    }
  });

  test('acepta los mexicanismos obligatorios (RF-38)', () {
    for (final palabra in [
      'chamba', 'chambear', 'chido', 'chida', 'padrísimo', 'padrísima', //
      'güey', 'neta', 'chamaco', 'chamaca', 'escuincle', 'escuincla', 'popote',
      'cuate', 'chavo', 'chava', 'chela', 'chafa', 'órale', 'híjole', 'ándale',
      'güero', 'güera', 'chilango', 'chilanga', 'apapacho', 'apapachar',
      'tianguis', 'mecate', 'itacate', 'tlapalería', 'jitomate', 'elote',
      'esquite', 'guajolote', 'papalote', 'petate', 'cobija', 'alberca',
      'chamarra', 'cacahuate', 'achichincle', 'changarro', 'antojito',
      'chancla', 'botana', 'metiche', 'platicar', 'chipote', 'huarache',
      'gacho', 'chale', 'fodongo', 'fodonga', 'chamuco', 'pachanga', 'naco',
      'chaparro', 'chaparra', 'cuete', 'mitote', 'molcajete', 'aguacate',
    ]) {
      expect(diccionario.contiene(normalizar(palabra)!), isTrue,
          reason: palabra);
    }
  });

  test('acepta las groserías pedidas, pero el bot no las usa (3.3, JR-16)', () {
    for (final palabra in [
      'naco', 'prietas', 'tortillera', 'conchudo', 'chucha', 'puñeta', //
      'gonorrea', 'desmadre', 'desmadrosa', 'valemadrista', 'chingazo',
      'putazos', 'putiza', 'güevón', 'güevonas', 'tetona', 'tetuda', 'culón',
      'culonas', 'pedorro', 'meona', 'pajeros', 'meretrices', 'zoofílica',
      'exhibicionistas', 'narcomenudeo', 'narcocorridos', 'ketamina',
      'culear', 'culeando', 'madreó', 'madrearon', 'emputado', 'emputé',
      'balacear', 'balacearon', 'valemadrismo', 'pedorrera', 'pedorrientas',
      'emputecer', 'emputezco', 'exhibitionism', 'strangled', 'güey',
      'huevonada', 'huevonear', 'huevoneando', 'meretricio', 'meretricias',
      'strangulate', 'strangulation', 'strangleholds', 'balacera', 'balaceras',
    ]) {
      expect(diccionario.contiene(normalizar(palabra)!), isTrue,
          reason: palabra);
      expect(comunes.rangoDe(normalizar(palabra)!), isNull, reason: palabra);
    }
    for (final palabra in ['mongólico', 'lencha']) {
      expect(diccionario.contiene(normalizar(palabra)!), isFalse,
          reason: palabra);
    }
  });

  test('acepta palabras de los dos idiomas, plurales y verbos (3.3)', () {
    for (final palabra in [
      'casa', 'casas', 'canción', 'niño', 'español', 'corrimos', 'jitomate', //
      'chapulines', 'apple', 'apples', 'running', 'house',
    ]) {
      expect(diccionario.contiene(normalizar(palabra)!), isTrue,
          reason: palabra);
    }
  });

  test('rechaza lo que no es palabra', () {
    for (final palabra in ['xyz', 'casaa', 'asdf', 'zzz']) {
      expect(diccionario.contiene(palabra), isFalse, reason: palabra);
    }
  });

  test('contiene las listas propias completas', () {
    final propias = {
      ...lista('propias/palabras.txt'),
      ...lista('propias/nombres.txt'),
      ...lista('propias/verbos.txt').expand(conjugarRegular),
    };
    expect(propias.where((p) => !diccionario.contiene(p)), isEmpty);
  });

  test('no contiene insultos de odio (3.3)', () {
    expect(lista('exclusiones/odio.txt').where(diccionario.contiene), isEmpty);
    expect(diccionario.contiene('kike'), isFalse);
    expect(diccionario.contiene('quique'), isTrue);
  });

  test('el bot y las pistas no tienen ninguna palabra excluida (3.3)', () {
    final reservadas = {
      ...lista('exclusiones/sexual.txt'),
      ...lista('exclusiones/sexual_verbos.txt').expand(conjugarRegular),
      ...lista('exclusiones/sensibles.txt'),
      ...lista('exclusiones/sensibles_verbos.txt').expand(conjugarRegular),
      ...lista('exclusiones/groserias.txt'),
      ...lista('exclusiones/groserias_verbos.txt').expand(conjugarRegular),
      ...lista('exclusiones/raras.txt'),
      ...lista('exclusiones/infantiles.txt'),
    };
    expect(comunes.palabras.toSet().intersection(reservadas), isEmpty);
    // Los jugadores sí pueden usarlas.
    expect(diccionario.contiene('mierda'), isTrue);
    expect(diccionario.contiene('orgasmo'), isTrue);
    expect(diccionario.contiene('suicidio'), isTrue);
    for (final rara in ['ños', 'ñor', 'ñas']) {
      expect(diccionario.contiene(rara), isTrue);
    }
    expect(
        lista('exclusiones/infantiles.txt')
            .where((p) => !diccionario.contiene(p)),
        isEmpty);
  });

  test('reserva las formas con cambio ortográfico: -car, -gar, -zar y -ger', () {
    for (final palabra in [
      'chingue', 'chinguen', 'cague', 'caguen', 'ahorque', 'esclavice', //
      'drogue', 'fornique', 'sodomice', 'erotice', 'descuartice', 'desvirgue',
      'cojo', 'coja', 'cojan', 'cojamos',
    ]) {
      expect(diccionario.contiene(palabra), isTrue, reason: palabra);
      expect(comunes.rangoDe(palabra), isNull, reason: palabra);
    }
  });

  test('el bot usa las palabras que se decidió permitir (3.3)', () {
    for (final palabra in [
      'ladrón', 'cárcel', 'espada', 'batalla', 'soldado', 'enemigo', //
      'sangre', 'veneno', 'cuchillo', 'golpe', 'bomba', 'vino', 'bruja',
      'fantasma', 'vampiro', 'esqueleto', 'calavera', 'viuda', 'enfermo',
      'virus', 'diabetes', 'autismo', 'embarazo', 'parto', 'gay', 'lesbiana',
      'negro', 'indio', 'loco', 'pecado', 'divorcio', 'gitano', 'segregación',
    ]) {
      expect(comunes.rangoDe(normalizar(palabra)!), isNotNull, reason: palabra);
    }
  });

  test('el bot no usa las que se decidió quitar (3.3)', () {
    for (final palabra in [
      'muerte', 'morir', 'matar', 'cadáver', 'violencia', 'guerra', 'sida', //
      'sidas', 'aids', 'adicción', 'éxtasis',
    ]) {
      expect(diccionario.contiene(normalizar(palabra)!), isTrue,
          reason: palabra);
      expect(comunes.rangoDe(normalizar(palabra)!), isNull, reason: palabra);
    }
  });

  test('cada letra tiene palabras comunes para el bot (JR-16)', () {
    expect(letrasEscasas(comunes.palabras, diccionario: palabras), isEmpty);
    // Ninguna palabra termina en ñ: solo la recibe si se la eligen, 3 veces
    // como máximo (JR-02, JR-11).
    expect(palabras.where((p) => p.endsWith('ñ')), isEmpty);
    expect(comunes.palabras.where((p) => p.startsWith('ñ')).length,
        greaterThanOrEqualTo(8));
  });

  test('las palabras de 1 y 2 letras son las revisadas (JR-04 a)', () {
    final cortas = lista('propias/cortas.txt');
    expect(cortas, hasLength(112));
    expect(palabras.where((p) => p.length < longitudMinimaComun).toSet(), cortas);
    for (final palabra in ['a', 'y', 'sí', 'no', 'I', 'an']) {
      expect(diccionario.contiene(normalizar(palabra)!), isTrue,
          reason: palabra);
    }
    expect(comunes.palabras.where((p) => p.length < longitudMinimaComun),
        isEmpty);
  });

  test('un verbo pronominal vale con -se y sin él (3.3)', () {
    for (final palabra in ['acurrucar', 'acurrucarse', 'acurrucó', 'dignar',
        'dignarse', 'endrogo', 'endrogarse', 'quejarse', 'arrepentirse',
        'atreverse', 'lavarse', 'irse']) {
      expect(diccionario.contiene(normalizar(palabra)!), isTrue,
          reason: palabra);
    }
    // Los demás pronombres pegados siguen fuera.
    for (final palabra in ['acurrucarme', 'hacerlo', 'dámelo']) {
      expect(diccionario.contiene(normalizar(palabra)!), isFalse,
          reason: palabra);
    }
  });

  test('completa los verbos que faltan en Wikidata', () {
    for (final palabra in [
      'suicidó', 'suicidado', 'cerciorarían', 'sonrojé', 'supervisa', //
      'irguió', 'yergue', 'inmiscuyó', 'asgo', 'desentienden', 'entrevista',
      'corroyó', 'reabastezcan', 'reinvirtieron', 'precaliento', 'fenezca',
    ]) {
      expect(diccionario.contiene(normalizar(palabra)!), isTrue,
          reason: palabra);
    }
    for (final palabra in ['suicido', 'suicidarse', 'drogarse', 'masturbarse']) {
      expect(diccionario.contiene(palabra), isTrue, reason: palabra);
      expect(comunes.rangoDe(palabra), isNull, reason: palabra);
    }
  });

  test('completa los participios, también los irregulares (3.3)', () {
    for (final raiz in ['escrit', 'hech', 'rot', 'dich', 'puest', 'tocad']) {
      for (final fin in ['o', 'a', 'os', 'as']) {
        expect(diccionario.contiene('$raiz$fin'), isTrue, reason: '$raiz$fin');
      }
    }
    // Las formas regulares inventadas siguen fuera.
    for (final falsa in ['escribida', 'rompidos', 'ponida', 'decidos']) {
      expect(diccionario.contiene(falsa), isFalse, reason: falsa);
    }
  });

  test('en inglés acepta días, meses, idiomas y nacionalidades (3.3)', () {
    expect(lista('propias/ingles.txt').where((p) => !diccionario.contiene(p)),
        isEmpty);
    for (final lugar in ['germany', 'australia', 'mexico', 'pakistan']) {
      expect(diccionario.contiene(lugar), isFalse, reason: lugar);
    }
  });

  test('cada letra tiene palabras para jugar (JR-07)', () {
    for (final letra in alfabeto) {
      expect(diccionario.contarPorInicio(letra), greaterThan(100),
          reason: letra);
    }
  });

  test('pesa y tarda en cargar menos que el límite (RNF-02, RNF-03)', () {
    expect(bytes.length, lessThan(40 * 1024 * 1024));
    final reloj = Stopwatch()..start();
    DiccionarioCompacto(leer('diccionario.bin'));
    ListaComun(leer('comunes.bin'));
    expect(reloj.elapsed, lessThan(const Duration(seconds: 2)));
  });
}
