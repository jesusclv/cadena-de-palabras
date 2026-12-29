/// Genera el diccionario completo y la lista común a partir de las fuentes
/// registradas en `fuentes.json` (RF-38).
///
/// Desde `tools/diccionario`:
///
///     dart run bin/preparar.dart          # genera los dos archivos
///     dart run bin/preparar.dart sumas    # calcula las sumas de `fuentes/`
library;

import 'dart:io';

import 'package:motor/motor.dart';
import 'package:preparar_diccionario/conjugacion.dart';
import 'package:preparar_diccionario/fuentes.dart';
import 'package:preparar_diccionario/lectores.dart';
import 'package:preparar_diccionario/ngram.dart';
import 'package:preparar_diccionario/preparacion.dart';

const String _descargas = 'fuentes';
const String _salida = '../../assets/diccionario';

/// Casos que leen las pruebas de Dart y de TypeScript (RNF-19).
const String _vectores = '../../test_vectors/diccionario.json';

/// Decisiones de la sección 10 de `docs/fuentes_diccionario.md`.
const int _tamanoScowl = 70;
const int _minimoDePersonas = 1000;

/// Palabras en español de la lista común. En inglés son las 10,000 de la lista
/// de frecuencia.
const int _comunesEnEspanol = 30000;

/// Usos que necesita un infinitivo con -se para aceptarse (sección 3.3).
const int _minimoConSe = 1000;

Future<void> main(List<String> argumentos) async {
  final registro = RegistroDeFuentes.leer(File('fuentes.json'));
  if (argumentos.contains('sumas')) {
    for (final fuente in registro.fuentes) {
      print('${fuente.id}: ${await sumaDe('$_descargas/${fuente.ruta}')}');
    }
    return;
  }

  final rutas = <String, String>{};
  try {
    for (final fuente in registro.fuentes.where((f) => !f.esNgram)) {
      rutas[fuente.id] = await verificar(fuente, _descargas);
    }
  } on FuenteInvalida catch (error) {
    stderr.writeln(error);
    exitCode = 1;
    return;
  }
  Iterable<String> lista(String ruta) => leerLista(File(ruta).readAsStringSync());

  final union =
      Union(cortas: normalizarLista(lista('propias/cortas.txt')));
  final wikidata = File(rutas['wikidata']!).openRead().transform(gzip.decoder);
  final participios = <String>{};
  await for (final forma in leerWikidata(wikidata, participios: participios)) {
    union.agregarUna('wikidata', forma);
  }
  union.agregar('participios', completarParticipios(participios));
  union.agregar('palabras propias', normalizarLista(lista('propias/palabras.txt')));
  union.agregar('verbos propios',
      lista('propias/verbos.txt').expand(conjugarRegular));
  final resumen =
      leerResumen(File(rutas['frecuencia_espanol']!).readAsStringSync());
  union.agregar(
      'infinitivos con -se',
      infinitivosConSe(resumen,
          palabras: union.palabras, minimo: _minimoConSe));
  final espanol = {...union.palabras};

  union.agregar(
      'scowl',
      leerScowl(File(rutas['scowl']!).readAsBytesSync(),
          tamanoMaximo: _tamanoScowl));

  union.agregar('ingles propias', normalizarLista(lista('propias/ingles.txt')));

  final ssa = <String, int>{};
  for (final archivo in archivosDeTexto(Directory(rutas['ssa']!))) {
    leerSsa(archivo.readAsStringSync(), ssa);
  }
  final ine = leerIne(File(rutas['ine']!).readAsBytesSync());
  union.agregar(
      'nombres', nombresFrecuentes([ine, ssa], minimo: _minimoDePersonas));

  union.agregar('nombres propios', normalizarLista(lista('propias/nombres.txt')));

  final odio =
      conInfinitivosEnSe(normalizarLista(lista('exclusiones/odio.txt')));
  final excluidas = conInfinitivosEnSe({
    ...odio,
    ...normalizarLista(lista('exclusiones/groserias.txt')),
    ...lista('exclusiones/groserias_verbos.txt').expand(conjugarRegular),
    ...normalizarLista(lista('exclusiones/sexual.txt')),
    ...lista('exclusiones/sexual_verbos.txt').expand(conjugarRegular),
    ...normalizarLista(lista('exclusiones/sensibles.txt')),
    ...lista('exclusiones/sensibles_verbos.txt').expand(conjugarRegular),
    ...normalizarLista(lista('exclusiones/raras.txt')),
  });
  final quitadas = union.excluir(odio);

  final comunes = {
    'espanol': clasificar(
      resumen
          .map((f) => f.palabra)
          .where((p) => espanol.contains(p) && !excluidas.contains(p))
          .take(_comunesEnEspanol),
      diccionario: union.palabras,
      excluidas: excluidas,
    ),
    'ingles': clasificar(
      leerFrecuencias(File(rutas['frecuencia_ingles']!).readAsStringSync()),
      diccionario: union.palabras,
      excluidas: excluidas,
    ),
  };
  // Se quitan al final para que la lista solo pierda esas palabras. Si se
  // excluyeran antes, entrarían otras sin revisar en su lugar.
  final infantiles = normalizarLista(lista('exclusiones/infantiles.txt'));
  final rangos = unirRangos([
    for (final c in comunes.values)
      {...c.rangos}..removeWhere((palabra, _) => infantiles.contains(palabra)),
    {
      for (final palabra in normalizarLista(lista('propias/comunes.txt')))
        palabra: rangosDeFrecuencia,
    },
  ]);

  final fueraDelDiccionario =
      rangos.keys.where((palabra) => !union.palabras.contains(palabra));
  if (fueraDelDiccionario.isNotEmpty) {
    throw StateError('La lista común no es un subconjunto: $fueraDelDiccionario');
  }
  final escasas = letrasEscasas(rangos.keys, diccionario: union.palabras);
  if (escasas.isNotEmpty) {
    throw StateError('Faltan palabras en propias/comunes.txt: cada letra '
        'necesita $minimoDeComunes y hay $escasas');
  }

  final version = registro.versionDiccionario;
  final diccionario = codificarDiccionario(union.palabras, version: version);
  final listaComun = codificarListaComun(rangos, version: version);
  Directory(_salida).createSync(recursive: true);
  File('$_salida/diccionario.bin').writeAsBytesSync(diccionario);
  File('$_salida/comunes.bin').writeAsBytesSync(listaComun);
  File(_vectores).writeAsStringSync(vectoresDelDiccionario(union.palabras,
      version: version, probadas: lista('test/vectores.txt')));

  _informar(union, quitadas, comunes, DiccionarioCompacto(diccionario),
      ListaComun(listaComun));
}

void _informar(Union union, Set<String> quitadas, Map<String, Comunes> comunes,
    DiccionarioCompacto diccionario, ListaComun lista) {
  print('Palabras nuevas por fuente: ${union.aportes}');
  print('Rechazos: ${union.rechazos}');
  print('Quitadas por odio: ${quitadas.length}');
  print('Diccionario: ${diccionario.cantidad} palabras');
  print('Lista común: ${lista.cantidad} palabras');
  print('letra  total  rango 1  rango 2  rango 3');
  for (final letra in alfabeto) {
    print([
      letra,
      diccionario.contarPorInicial(letra),
      for (var rango = 1; rango <= rangosDeFrecuencia; rango++)
        lista.palabrasCon(letra, rango: rango).length,
    ].join('\t'));
  }
  for (final MapEntry(key: idioma, value: resultado) in comunes.entries) {
    final faltantes = resultado.faltantes;
    print('Frecuentes que faltan en $idioma (${faltantes.length}): '
        '${faltantes.join(' ')}');
  }
}
