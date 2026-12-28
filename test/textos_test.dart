/// Todos los textos visibles están en los archivos ARB (RNF-15).
library;

import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:flutter_test/flutter_test.dart';

/// Marca, en la misma línea, un texto que el jugador nunca ve.
const _marca = '// no-visible:';

final _conLetras = RegExp(r'\p{L}', unicode: true);

/// Los textos con letras de [codigo] que no son de un `import` ni llevan la
/// [_marca], como `línea: texto`.
List<String> textosEnCodigo(String codigo) {
  final resultado = parseString(content: codigo);
  final lineas = codigo.split('\n');
  final buscador = _Buscador();
  resultado.unit.accept(buscador);
  return [
    for (final texto in buscador.encontrados)
      if (resultado.lineInfo.getLocation(texto.offset).lineNumber
          case final linea when !lineas[linea - 1].contains(_marca))
        '$linea: ${texto.toSource()}',
  ];
}

class _Buscador extends RecursiveAstVisitor<void> {
  final encontrados = <StringLiteral>[];

  // Las rutas de import, export y part no son textos.
  @override
  void visitImportDirective(ImportDirective node) {}
  @override
  void visitExportDirective(ExportDirective node) {}
  @override
  void visitPartDirective(PartDirective node) {}
  @override
  void visitPartOfDirective(PartOfDirective node) {}

  @override
  void visitSimpleStringLiteral(SimpleStringLiteral node) {
    if (_conLetras.hasMatch(node.value)) encontrados.add(node);
  }

  @override
  void visitStringInterpolation(StringInterpolation node) {
    final fijo = node.elements.whereType<InterpolationString>();
    if (fijo.any((parte) => _conLetras.hasMatch(parte.value))) {
      encontrados.add(node);
    }
    super.visitStringInterpolation(node);
  }
}

void main() {
  test('no hay textos escritos en el código', () {
    final archivos = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((a) => a.path.endsWith('.dart'))
        // Generados a partir de los ARB.
        .where((a) => !a.path.startsWith('lib/l10n/'));
    expect(archivos, isNotEmpty);
    expect(
      [
        for (final archivo in archivos)
          for (final texto in textosEnCodigo(archivo.readAsStringSync()))
            '${archivo.path}:$texto',
      ],
      isEmpty,
      reason:
          'Pásalos a lib/l10n/*.arb. Si el jugador nunca ve el texto, '
          'agrega "$_marca motivo" en la misma línea.',
    );
  });

  test('la búsqueda detecta los textos y respeta las excepciones', () {
    expect(textosEnCodigo("import 'a.dart';\nfinal a = Text('Hola');"), [
      "2: 'Hola'",
    ]);
    expect(textosEnCodigo(r"final a = Text('Turno de $x');"), hasLength(1));
    expect(textosEnCodigo(r"final a = Text('$x / $y');"), isEmpty);
    expect(textosEnCodigo("final a = Key('x'); $_marca clave"), isEmpty);
    expect(textosEnCodigo("// Un 'comentario'\nfinal a = 1;"), isEmpty);
  });

  test('español e inglés tienen los mismos textos, sin vacíos', () {
    Map<String, String> leer(String idioma) => {
      for (final MapEntry(:key, :value) in (jsonDecode(
        File('lib/l10n/textos_$idioma.arb').readAsStringSync(),
      ) as Map<String, dynamic>).entries)
        if (!key.startsWith('@')) key: value as String,
    };
    final es = leer('es');
    final en = leer('en');
    expect(en.keys.toSet(), es.keys.toSet());
    expect(
      [...es.values, ...en.values].where((t) => t.trim().isEmpty),
      isEmpty,
    );
  });
}
