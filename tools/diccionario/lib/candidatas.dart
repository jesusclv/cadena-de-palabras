/// Palabras frecuentes que faltan en el diccionario, para revisión (RF-38).
library;

import 'package:motor/motor.dart';

import 'ngram.dart';

/// Un verbo con pronombres pegados: *decirle*, *haciéndoselo*.
///
/// El diccionario no los acepta (docs/fuentes_diccionario.md, sección 10).
bool llevaPronombre(String palabra, bool Function(String) existe) {
  final pronombres = RegExp(
      r'(?:(?:me|te|se|nos|os)?(?:lo|la|le|los|las|les)|(?:se|te)?(?:me|te|nos|os)|se)$');
  final corte = palabra.indexOf(pronombres);
  if (corte < 2) return false;
  final verbo = palabra.substring(0, corte);
  return existe(verbo) && RegExp(r'(?:[aei]r|ndo)$').hasMatch(verbo);
}

/// Las palabras de [resumen] que casi siempre van en minúsculas, aparecen al
/// menos [minimo] veces y no están en el diccionario ni entre las [excluidas].
/// Conserva el orden de frecuencia.
List<Frecuencia> palabrasCandidatas(Iterable<Frecuencia> resumen,
        {required Diccionario diccionario,
        required Set<String> excluidas,
        required int minimo}) =>
    [
      for (final f in resumen)
        if (f.minusculas >= minimo &&
            f.minusculas >= 2 * f.mayusculas &&
            !diccionario.contiene(f.palabra) &&
            !excluidas.contains(f.palabra))
          f,
    ];
