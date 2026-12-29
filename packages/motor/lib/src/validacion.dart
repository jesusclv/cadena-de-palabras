/// Validación de una palabra (JR-04, JR-05).
library;

import 'diccionario.dart';
import 'normalizacion.dart';

/// Por qué se rechaza una palabra (JR-08). El texto que ve el jugador sale de
/// los archivos ARB de la app (RNF-15).
enum MotivoRechazo {
  /// Tiene algo distinto de a–z y ñ después de normalizar (JR-04 b).
  caracteresInvalidos,

  /// Está vacía o tiene menos de [longitudMinima] letras (JR-04 a).
  muyCorta,

  /// No empieza con las letras que se piden (JR-04 c).
  inicioIncorrecto,

  /// No está en el diccionario (JR-04 d).
  noEstaEnDiccionario,

  /// Ya se usó en la partida, en cualquiera de los idiomas (JR-04 e, JR-05).
  repetida,
}

/// Resultado de [validarPalabra].
sealed class ResultadoValidacion {
  const ResultadoValidacion();
}

/// La palabra cumple todas las condiciones de JR-04.
final class PalabraValida extends ResultadoValidacion {
  /// La palabra normalizada: es la que se guarda como usada.
  final String palabra;

  const PalabraValida(this.palabra);
}

/// La palabra no cumple alguna condición de JR-04.
final class PalabraRechazada extends ResultadoValidacion {
  final MotivoRechazo motivo;

  const PalabraRechazada(this.motivo);
}

/// Valida lo que escribió el jugador según JR-04.
///
/// [usadas] contiene las palabras aceptadas en la partida, ya normalizadas.
/// Como se comparan normalizadas y el diccionario es una sola unión, una
/// palabra de los dos idiomas cuenta como la misma (JR-05).
///
/// Si fallan varias condiciones, informa la primera en el orden de
/// [MotivoRechazo]. Lanza [ArgumentError] si [inicioObjetivo] no son letras
/// normalizadas (JR-03).
ResultadoValidacion validarPalabra({
  required String entrada,
  required String inicioObjetivo,
  required Diccionario diccionario,
  required Set<String> usadas,
}) {
  if (normalizar(inicioObjetivo) != inicioObjetivo) {
    throw ArgumentError.value(
        inicioObjetivo, 'inicioObjetivo', 'no son letras normalizadas');
  }

  final palabra = normalizar(entrada);
  if (palabra == null) {
    // normalizar() también devuelve null si no se escribió nada.
    return PalabraRechazada(entrada.trim().isEmpty
        ? MotivoRechazo.muyCorta
        : MotivoRechazo.caracteresInvalidos);
  }
  if (palabra.length < longitudMinima) {
    return const PalabraRechazada(MotivoRechazo.muyCorta);
  }
  if (!palabra.startsWith(inicioObjetivo)) {
    return const PalabraRechazada(MotivoRechazo.inicioIncorrecto);
  }
  if (!diccionario.contiene(palabra)) {
    return const PalabraRechazada(MotivoRechazo.noEstaEnDiccionario);
  }
  if (usadas.contains(palabra)) {
    return const PalabraRechazada(MotivoRechazo.repetida);
  }
  return PalabraValida(palabra);
}
