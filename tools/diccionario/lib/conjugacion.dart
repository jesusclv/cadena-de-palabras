/// Conjugación de los verbos regulares que faltan en Wikidata (RF-38).
library;

import 'package:motor/motor.dart';

const _personas = {
  'ar': [
    'o as a amos ais an', // presente
    'aba abas abamos abais aban', // imperfecto
    'e aste o asteis aron', // pretérito
    'e es emos eis en', // subjuntivo
    'ara aras aramos arais aran', // subjuntivo imperfecto
    'ase ases asemos aseis asen',
    'are ares aremos areis aren', // subjuntivo futuro
    'ad ando ado ada ados adas', // imperativo, gerundio y participio
  ],
  'er': ['o es e emos eis en', 'ed', ..._erIr],
  'ir': ['o es e imos is en', 'id', ..._erIr],
};

const _erIr = [
  'ia ias iamos iais ian',
  'i iste io imos isteis ieron',
  'a as amos ais an',
  'iera ieras ieramos ierais ieran',
  'iese ieses iesemos ieseis iesen',
  'iere ieres ieremos iereis ieren',
  'iendo ido ida idos idas',
];

/// Futuro y condicional: se agregan al infinitivo.
const _sobreInfinitivo = 'e as a emos eis an ia ias iamos iais ian';

/// Todas las formas simples de [infinitivo], normalizadas.
///
/// Solo sirve para verbos regulares: *nadar*, *tejer*. Cambia `c`, `g` y `z`
/// antes de `e` (*tocar*, *toque*), y `g` por `j` antes de `a` y `o` en los que
/// terminan en -ger (*coger*, *cojo*). Lanza [FormatException] si el verbo cambia
/// de otra forma según su terminación, como *leer* o *dirigir*; no detecta los
/// irregulares por su raíz, como *contar*. Esos van en `propias/palabras.txt`.
Set<String> conjugarRegular(String infinitivo) {
  final verbo = normalizar(infinitivo);
  final terminacion =
      verbo == null || verbo.length < 4 ? '' : verbo.substring(verbo.length - 2);
  final personas = _personas[terminacion];
  if (verbo == null || personas == null) {
    throw FormatException('No es un infinitivo', infinitivo);
  }
  final raiz = verbo.substring(0, verbo.length - 2);
  final esGer = verbo.endsWith('ger');
  if (terminacion != 'ar' &&
      !esGer &&
      RegExp(r'([aeiouñcg]|ll)$').hasMatch(raiz)) {
    throw FormatException('No es un verbo regular', infinitivo);
  }
  return {
    verbo,
    for (final final_ in _sobreInfinitivo.split(' ')) '$verbo$final_',
    for (final tiempo in personas)
      for (final final_ in tiempo.split(' '))
        switch (final_[0]) {
          'e' when terminacion == 'ar' => '${_antesDeE(raiz)}$final_',
          'a' || 'o' when esGer =>
            '${raiz.substring(0, raiz.length - 1)}j$final_',
          _ => '$raiz$final_',
        },
  };
}

String _antesDeE(String raiz) {
  final inicio = raiz.substring(0, raiz.length - 1);
  return switch (raiz[raiz.length - 1]) {
    'c' => '${inicio}qu',
    'g' => '${inicio}gu',
    'z' => '${inicio}c',
    _ => raiz,
  };
}
