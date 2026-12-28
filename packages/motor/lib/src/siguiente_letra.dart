/// Cálculo de la siguiente letra objetivo (JR-06, JR-07).
library;

import 'diccionario.dart';
import 'jr18.dart';

/// Palabras sin usar que necesita una letra para ser viable (JR-07). Es el
/// valor inicial: el administrador puede cambiarlo con Remote Config (RF-34).
const int umbralViablePredeterminado = 5;

/// Las letras viables (JR-07), en el orden de [alfabeto].
///
/// [usadas] contiene las palabras aceptadas en la partida, ya normalizadas.
List<String> letrasViables({
  required Diccionario diccionario,
  required Set<String> usadas,
  int umbral = umbralViablePredeterminado,
}) =>
    [
      for (final letra in alfabeto)
        if (palabrasSinUsar(letra, diccionario, usadas) >= umbral) letra,
    ];

/// La letra objetivo después de aceptar [palabra], ya normalizada.
///
/// Es la última letra de la palabra (JR-06). Si no es viable, se elige entre
/// las viables con [semilla] y el algoritmo de JR-18, para que ambos teléfonos
/// obtengan la misma (JR-07). Devuelve `null` si no queda ninguna letra viable:
/// la partida termina por puntos (JR-14).
///
/// [palabra] siempre cuenta como usada, esté o no en [usadas].
String? siguienteLetra({
  required String palabra,
  required Diccionario diccionario,
  required Set<String> usadas,
  required Semilla semilla,
  int umbral = umbralViablePredeterminado,
}) {
  final ultima = palabra.isEmpty ? '' : palabra[palabra.length - 1];
  if (!alfabeto.contains(ultima)) {
    throw ArgumentError.value(palabra, 'palabra', 'no está normalizada');
  }

  final usadasConPalabra = {...usadas, palabra};
  if (palabrasSinUsar(ultima, diccionario, usadasConPalabra) >= umbral) return ultima;

  return letraDeRespaldo(
    semilla,
    letrasViables(
      diccionario: diccionario,
      usadas: usadasConPalabra,
      umbral: umbral,
    ),
  );
}

/// Cuántas palabras del diccionario que empiezan con [letra] siguen sin usarse
/// (JR-07).
///
/// Solo resta las usadas que están en el diccionario, porque las demás no
/// forman parte del total.
int palabrasSinUsar(String letra, Diccionario diccionario, Set<String> usadas) {
  final gastadas = usadas
      .where((usada) => usada.startsWith(letra) && diccionario.contiene(usada))
      .length;
  return diccionario.contarPorInicial(letra) - gastadas;
}
