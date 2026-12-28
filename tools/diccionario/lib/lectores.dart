/// Un lector por cada fuente aprobada en `docs/fuentes_diccionario.md`.
///
/// Ninguno normaliza: devuelven el texto original, y `preparar()` aplica la
/// única función de normalización del proyecto (JR-03).
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml_events.dart';

/// Español, como lengua de un lexema de Wikidata.
const String _espanol = 'Q1321';

/// Rasgo gramatical de los participios.
const String _participio = 'Q814722';

/// Categoría de los verbos.
const String _verbo = 'Q24905';

/// Categorías de Wikidata que no son palabras del idioma: nombres propios (los
/// de pila vienen de otras fuentes y los demás no se admiten, sección 3.3),
/// abreviaturas, partes de palabras y letras.
const Set<String> categoriasExcluidas = {
  'Q147276', // nombre propio
  'Q202444', // nombre de pila
  'Q101352', // apellido
  'Q7884789', // topónimo
  'Q102786', // abreviatura
  'Q101244', // acrónimo
  'Q918270', // siglas
  'Q62155', // afijo
  'Q134830', // prefijo
  'Q102047', // sufijo
  'Q9788', // letra
  'Q3841820', // símbolo
};

/// Las formas en español de un volcado de lexemas de Wikidata, línea por línea.
/// Reúne aparte los [participios], que Wikidata marca con un rasgo gramatical.
///
/// De un verbo pronominal, *acurrucarse*, da también el infinitivo sin -se
/// (sección 3.3). Wikidata sí incluye sus demás formas.
Stream<String> leerWikidata(Stream<List<int>> json,
    {Set<String>? participios}) async* {
  final lineas = json.transform(utf8.decoder).transform(const LineSplitter());
  await for (final linea in lineas) {
    // Descarta casi todas las líneas sin interpretar el JSON.
    if (!linea.contains('"language":"$_espanol"')) continue;
    final texto =
        linea.endsWith(',') ? linea.substring(0, linea.length - 1) : linea;
    final lexema = jsonDecode(texto) as Map<String, dynamic>;
    if (lexema['language'] != _espanol ||
        categoriasExcluidas.contains(lexema['lexicalCategory'])) {
      continue;
    }
    for (final lema in _enEspanol(lexema['lemmas'])) {
      yield lema;
      if (lexema['lexicalCategory'] == _verbo &&
          RegExp(r'[aeií]rse$').hasMatch(lema)) {
        yield lema.substring(0, lema.length - 2);
      }
    }
    for (final forma
        in (lexema['forms'] as List<dynamic>).cast<Map<String, dynamic>>()) {
      final textos = _enEspanol(forma['representations']);
      final rasgos = forma['grammaticalFeatures'];
      if (rasgos is List && rasgos.contains(_participio)) {
        participios?.addAll(textos);
      }
      yield* Stream.fromIterable(textos);
    }
  }
}

/// Los textos marcados como español (`es`, `es-mx`...). Wikidata escribe `[]`
/// cuando no hay ninguno.
Iterable<String> _enEspanol(Object? textos) => textos is! Map<String, dynamic>
    ? const []
    : [
        for (final MapEntry(key: idioma, value: texto) in textos.entries)
          if (idioma == 'es' || idioma.startsWith('es-'))
            (texto as Map<String, dynamic>)['value'] as String,
      ];

/// Las palabras de SCOWL hasta [tamanoMaximo], del `.tar.gz` original.
///
/// Usa las listas comunes y las de Estados Unidos y Reino Unido. Omite nombres
/// propios, abreviaturas y contracciones, que SCOWL guarda aparte.
Iterable<String> leerScowl(Uint8List tarGz, {required int tamanoMaximo}) sync* {
  final nombre = RegExp(
      r'/final/(?:english|american|british|british_z|variant_1)-words\.(\d+)$');
  final tar = TarDecoder().decodeBytes(const GZipDecoder().decodeBytes(tarGz));
  for (final archivo in tar.files) {
    final partes = nombre.firstMatch(archivo.name);
    if (partes == null || int.parse(partes[1]!) > tamanoMaximo) continue;
    yield* const LineSplitter().convert(latin1.decode(archivo.content));
  }
}

/// Personas por nombre en el Excel del INE. Separa los nombres compuestos:
/// cada parte suma las personas del nombre completo.
Map<String, int> leerIne(Uint8List xlsx) {
  final zip = ZipDecoder().decodeBytes(xlsx);
  String texto(ArchiveFile archivo) => utf8.decode(archivo.content);

  final compartidos = <String>[];
  final cadenas = zip.findFile('xl/sharedStrings.xml');
  if (cadenas != null) {
    for (final si in _elementos(texto(cadenas), 'si')) {
      compartidos.add(si.findAllElementsText('t'));
    }
  }

  final personas = <String, int>{};
  final hoja = RegExp(r'^xl/worksheets/sheet\d+\.xml$');
  for (final archivo in zip.files.where((a) => hoja.hasMatch(a.name))) {
    for (final fila in _elementos(texto(archivo), 'row')) {
      final celdas = fila.celdas(compartidos);
      // Las filas de datos empiezan con su número de orden.
      if (celdas.length < 3 || int.tryParse(celdas[0].trim()) == null) continue;
      final cantidad = num.parse(celdas[2]).round();
      for (final parte in celdas[1].trim().split(RegExp(r'\s+')).toSet()) {
        personas.update(parte, (n) => n + cantidad, ifAbsent: () => cantidad);
      }
    }
  }
  return personas;
}

/// Suma en [personas] los nombres de un archivo anual de la SSA, con líneas
/// `Nombre,sexo,personas`.
void leerSsa(String contenido, Map<String, int> personas) {
  for (final linea in const LineSplitter().convert(contenido)) {
    final campos = linea.split(',');
    if (campos.length != 3) {
      throw FormatException('Línea inesperada de la SSA', linea);
    }
    final cantidad = int.parse(campos[2]);
    personas.update(campos[0], (n) => n + cantidad, ifAbsent: () => cantidad);
  }
}

/// Las palabras de una lista de `orgtre`, de la más frecuente a la menos.
Iterable<String> leerFrecuencias(String csv) => const LineSplitter()
    .convert(csv)
    .skip(1)
    .map((linea) => linea.split(',').first);

/// Una lista propia o de exclusión: palabras separadas por espacios o saltos de
/// línea. Lo que sigue a `#` es un comentario.
Iterable<String> leerLista(String contenido) => const LineSplitter()
    .convert(contenido)
    .expand((linea) => linea.split('#').first.split(RegExp(r'\s+')))
    .where((palabra) => palabra.isNotEmpty);

/// Los elementos [nombre] de un XML, uno por uno.
Iterable<_Elemento> _elementos(String xml, String nombre) sync* {
  List<XmlEvent>? actual;
  for (final evento in parseEvents(xml)) {
    if (evento is XmlStartElementEvent && evento.localName == nombre) {
      actual = [];
      if (evento.isSelfClosing) {
        yield _Elemento(actual);
        actual = null;
      }
    } else if (evento is XmlEndElementEvent && evento.localName == nombre) {
      if (actual != null) yield _Elemento(actual);
      actual = null;
    } else {
      actual?.add(evento);
    }
  }
}

class _Elemento {
  final List<XmlEvent> _eventos;

  _Elemento(this._eventos);

  /// El texto de todos los elementos [nombre], unido.
  String findAllElementsText(String nombre) {
    final texto = StringBuffer();
    var dentro = false;
    for (final evento in _eventos) {
      if (evento is XmlStartElementEvent && evento.localName == nombre) {
        dentro = !evento.isSelfClosing;
      } else if (evento is XmlEndElementEvent && evento.localName == nombre) {
        dentro = false;
      } else if (dentro && evento is XmlTextEvent) {
        texto.write(evento.value);
      }
    }
    return texto.toString();
  }

  /// El valor de cada celda de una fila de Excel.
  List<String> celdas(List<String> compartidos) {
    final valores = <String>[];
    String? tipo;
    var dentro = false;
    for (final evento in _eventos) {
      if (evento is XmlStartElementEvent) {
        if (evento.localName == 'c') {
          valores.add('');
          tipo = null;
          for (final atributo in evento.attributes) {
            if (atributo.localName == 't') tipo = atributo.value;
          }
        } else if (evento.localName == 'v' || evento.localName == 't') {
          dentro = !evento.isSelfClosing;
        }
      } else if (evento is XmlEndElementEvent) {
        dentro = false;
      } else if (dentro && evento is XmlTextEvent) {
        valores.last +=
            tipo == 's' ? compartidos[int.parse(evento.value)] : evento.value;
      }
    }
    return valores;
  }
}
