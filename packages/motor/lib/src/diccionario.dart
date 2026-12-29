/// Consulta del diccionario (JR-04 d, JR-05, JR-07), sin decidir cómo se guarda.
library;

/// Longitud mínima de una palabra ya normalizada (JR-04 a).
///
/// Es la única definición del valor: la usan la validación y la herramienta
/// que prepara el diccionario (RF-38). Si cambia la decisión de la sección 3.3
/// de la especificación, hay que regenerar el diccionario.
const int longitudMinima = 1;

/// Un conjunto de palabras normalizadas en el que se busca y se cuenta: el
/// [Diccionario] completo o la lista común.
abstract interface class ConjuntoDePalabras {
  /// Indica si [palabra], ya normalizada, está en el conjunto.
  bool contiene(String palabra);

  /// Cuántas palabras empiezan con [inicio], que tiene una letra o más, usadas o
  /// no.
  int contarPorInicio(String inicio);
}

/// La unión de las palabras en español, en inglés y de nombres propios.
///
/// Toda implementación debe cumplir:
///
/// - Solo contiene palabras ya normalizadas con `normalizar()` (JR-03).
/// - Solo contiene palabras de al menos [longitudMinima] letras, para que
///   [contarPorInicio] cuente únicamente palabras que se pueden jugar (JR-07).
/// - No tiene repetidas: una palabra que existe en los dos idiomas aparece una
///   sola vez (JR-05).
abstract interface class Diccionario implements ConjuntoDePalabras {}
