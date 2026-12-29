/// Con qué letras debe empezar la siguiente palabra (JR-06, JR-07).
library;

import 'dart:math';

import 'diccionario.dart';
import 'jr18.dart';
import 'normalizacion.dart';

/// Las letras viables (JR-07), en el orden de [alfabeto].
///
/// [usadas] contiene las palabras aceptadas en la partida, ya normalizadas.
List<String> letrasViables({
  required Diccionario diccionario,
  required Set<String> usadas,
  required int umbral,
}) =>
    [
      for (final letra in alfabeto)
        if (palabrasSinUsar(letra, diccionario, usadas) >= umbral) letra,
    ];

/// Con qué debe empezar la palabra que sigue a [palabra], ya normalizada.
///
/// Son sus últimas letras (JR-06): tantas como [letras], si a [comunes] le quedan
/// [minimoConVarias] palabras sin usar o más con ese inicio. Si no, una letra
/// menos, y así hasta llegar a una, que solo necesita [umbral] palabras de
/// [diccionario]. Si ni la última letra es viable, se elige entre las viables con [semilla] y el algoritmo de
/// JR-18, para que ambos teléfonos obtengan la misma (JR-07). Devuelve `null` si
/// no queda ninguna letra viable: la partida termina (JR-14).
///
/// [palabra] siempre cuenta como usada, esté o no en [usadas].
String? siguienteInicio({
  required String palabra,
  required int letras,
  required Diccionario diccionario,
  required ConjuntoDePalabras comunes,
  required Set<String> usadas,
  required Semilla semilla,
  required int minimoConVarias,
  required int umbral,
}) {
  if (palabra.isEmpty || normalizar(palabra) != palabra) {
    throw ArgumentError.value(palabra, 'palabra', 'no está normalizada');
  }

  final usadasConPalabra = {...usadas, palabra};
  for (var n = min(letras, palabra.length); n >= 1; n--) {
    final inicio = palabra.substring(palabra.length - n);
    final alcanza = n == 1
        ? palabrasSinUsar(inicio, diccionario, usadasConPalabra) >= umbral
        : palabrasSinUsar(inicio, comunes, usadasConPalabra) >= minimoConVarias;
    if (alcanza) return inicio;
  }

  return letraDeRespaldo(
    semilla,
    letrasViables(
      diccionario: diccionario,
      usadas: usadasConPalabra,
      umbral: umbral,
    ),
  );
}

/// Cuántas palabras de [conjunto] que empiezan con [inicio] siguen sin usarse
/// (JR-07).
///
/// Solo resta las usadas que están en [conjunto], porque las demás no forman
/// parte del total.
int palabrasSinUsar(
    String inicio, ConjuntoDePalabras conjunto, Set<String> usadas) {
  final gastadas = usadas
      .where((usada) => usada.startsWith(inicio) && conjunto.contiene(usada))
      .length;
  return conjunto.contarPorInicio(inicio) - gastadas;
}
