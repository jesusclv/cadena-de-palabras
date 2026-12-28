import 'package:preparar_diccionario/conjugacion.dart';
import 'package:test/test.dart';

/// RF-38: formas de los verbos regulares que faltan en Wikidata.
void main() {
  test('conjuga verbos en -ar, -er e -ir', () {
    expect(
        conjugarRegular('nadar'),
        containsAll([
          'nadar', 'nado', 'nadaba', 'nade', 'nadaremos', 'nadaria', //
          'nadaramos', 'nadando', 'nadadas',
        ]));
    expect(conjugarRegular('nadar'), hasLength(46));
    expect(conjugarRegular('tejer'),
        containsAll(['tejemos', 'tejio', 'tejia', 'tejan', 'tejiendo']));
    expect(conjugarRegular('tejer'), hasLength(55));
    expect(conjugarRegular('vivir'), containsAll(['vivimos', 'vivis', 'vivid']));
    expect(conjugarRegular('vivir'), isNot(contains('vivemos')));
  });

  test('ajusta c, g y z antes de e', () {
    expect(conjugarRegular('tocar'), containsAll(['toque', 'toco', 'tocara']));
    expect(conjugarRegular('tocar'), isNot(contains('toce')));
    expect(conjugarRegular('pagar'), contains('paguemos'));
    expect(conjugarRegular('cruzar'), containsAll(['cruce', 'cruzo']));
  });

  test('cambia g por j en los verbos en -ger', () {
    final formas = conjugarRegular('coger');
    expect(formas, containsAll([
      'cojo', 'coja', 'cojas', 'cojan', 'cojamos', 'cojais', 'coge', //
      'cogio', 'cogiera', 'cogido',
    ]));
    expect(formas, isNot(contains('coga')));
    expect(formas, hasLength(55));
  });

  test('rechaza lo que no sabe conjugar', () {
    for (final verbo in ['leer', 'dirigir', 'nacer', 'mesa', 'ir', '']) {
      expect(() => conjugarRegular(verbo), throwsFormatException,
          reason: verbo);
    }
  });
}
