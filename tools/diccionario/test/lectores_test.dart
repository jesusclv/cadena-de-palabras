import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:preparar_diccionario/lectores.dart';
import 'package:test/test.dart';

/// Los lectores, con muestras escritas a mano: la CI no tiene las descargas.
void main() {
  Uint8List bytes(String texto) => utf8.encode(texto);

  test('Wikidata: lemas y formas en español, sin nombres propios', () async {
    String lexema(String lengua, String categoria, String lema,
            Map<String, String> formas) =>
        jsonEncode({
          'type': 'lexeme',
          'language': lengua,
          'lexicalCategory': categoria,
          'lemmas': {
            'es': {'language': 'es', 'value': lema},
          },
          'forms': [
            for (final MapEntry(key: idioma, value: forma) in formas.entries)
              {
                'representations': {
                  idioma: {'language': idioma, 'value': forma},
                },
              },
            {'representations': <Object>[]},
          ],
        });
    final volcado = [
      '[',
      '${lexema('Q1321', 'Q1084', 'árbol', {'es': 'árboles', 'es-mx': 'arbolitos', 'fr': 'arbre'})},',
      '${lexema('Q1321', 'Q147276', 'México', {'es': 'México'})},',
      '${lexema('Q1321', 'Q24905', 'reírse', {'es': 'río'})},',
      '${lexema('Q1321', 'Q1084', 'arse', {})},',
      lexema('Q150', 'Q1084', 'maison', {'es': 'maisons'}),
      ']',
    ].join('\n');
    // En trozos, para comprobar que una ñ o un acento partidos se unen bien.
    final trozos = Stream.fromIterable(
        [for (final byte in bytes(volcado)) [byte]]);
    expect(await leerWikidata(trozos).toList(),
        ['árbol', 'árboles', 'arbolitos', 'reírse', 'reír', 'río', 'arse']);
  });

  test('Wikidata: reúne los participios por su rasgo gramatical', () async {
    Map<String, Object> forma(String valor, List<String> rasgos) => {
          'representations': {
            'es': {'language': 'es', 'value': valor},
          },
          'grammaticalFeatures': rasgos,
        };
    final volcado = jsonEncode({
      'language': 'Q1321',
      'lexicalCategory': 'Q24905',
      'lemmas': {
        'es': {'language': 'es', 'value': 'romper'},
      },
      'forms': [
        forma('roto', ['Q110786', 'Q499327', 'Q814722']),
        forma('rompo', ['Q110786']),
      ],
    });
    final participios = <String>{};
    expect(
        await leerWikidata(Stream.value(bytes(volcado)),
                participios: participios)
            .toList(),
        ['romper', 'roto', 'rompo']);
    expect(participios, {'roto'});
  });

  test('SCOWL: solo palabras, hasta el tamaño pedido y en Latin-1', () {
    final tar = Archive();
    void agregar(String nombre, String contenido) => tar.addFile(
        ArchiveFile.bytes('scowl/final/$nombre', latin1.encode(contenido)));
    agregar('english-words.10', "dog\ndog's\n");
    agregar('american-words.70', 'color\n');
    agregar('british-words.70', 'colour\nfaçade\n');
    agregar('english-words.80', 'qi\n');
    agregar('english-upper.10', 'Monday\n');
    agregar('english-abbreviations.10', 'etc\n');
    final comprimido =
        const GZipEncoder().encodeBytes(TarEncoder().encodeBytes(tar));
    expect(leerScowl(comprimido, tamanoMaximo: 70),
        unorderedEquals(['dog', "dog's", 'color', 'colour', 'façade']));
  });

  test('INE: separa los nombres compuestos y suma las dos hojas', () {
    const espacio = 'xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"';
    String hoja(String filas) =>
        '<worksheet $espacio><sheetData>$filas</sheetData></worksheet>';
    final zip = Archive()
      ..addFile(ArchiveFile.bytes('xl/sharedStrings.xml', bytes(
          '<sst $espacio><si><t>Nombre</t></si><si><t>MARIA CARMEN</t></si>'
          '<si><r><t>BEGO</t></r><r><t>ÑA</t></r></si></sst>')))
      ..addFile(ArchiveFile.bytes('xl/worksheets/sheet1.xml', bytes(hoja(
          '<row><c t="inlineStr"><is><t>Orden</t></is></c><c t="s"><v>0</v></c></row>'
          '<row><c><v>1</v></c><c t="s"><v>1</v></c><c><v>30</v></c><c><v>62.6</v></c></row>'))))
      ..addFile(ArchiveFile.bytes('xl/worksheets/sheet2.xml', bytes(hoja(
          '<row/><row><c><v>1</v></c><c t="s"><v>2</v></c><c><v>5</v></c></row>'
          '<row><c><v>2</v></c><c t="inlineStr"><is><t>MARIA MARIA</t></is></c><c><v>2</v></c></row>'))));
    expect(leerIne(ZipEncoder().encodeBytes(zip)),
        {'MARIA': 32, 'CARMEN': 30, 'BEGOÑA': 5});
  });

  test('SSA: suma los años y los sexos, y rechaza líneas dañadas', () {
    final personas = <String, int>{};
    leerSsa('Lupita,F,10\nLupita,M,5\r\n', personas);
    leerSsa('Lupita,F,7\nMary,F,1\n', personas);
    expect(personas, {'Lupita': 22, 'Mary': 1});
    expect(() => leerSsa('Lupita;F;10', personas), throwsFormatException);
  });

  test('orgtre: conserva el orden de frecuencia y omite el encabezado', () {
    expect(leerFrecuencias('ngram,freq,cumshare,en\nde,9,0.1,of\nla,8,0.2,the\n'),
        ['de', 'la']);
  });

  test('listas propias: ignora comentarios y líneas vacías', () {
    expect(leerLista('# Título\n\njitomate # México\n ejote  ejotes \n'),
        ['jitomate', 'ejote', 'ejotes']);
  });
}
