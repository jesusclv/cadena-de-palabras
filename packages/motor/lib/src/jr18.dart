/// JR-18: algoritmo determinista para las opciones de letra (JR-02) y la letra
/// de respaldo (JR-07).
///
/// Debe dar exactamente el mismo resultado que `functions/src/shared/jr18.ts`.
/// Cualquier cambio se hace en los dos archivos y se regeneran los vectores
/// compartidos (`test_vectors/jr18.json`).
///
/// En Dart los enteros son de 64 bits; todas las operaciones se reducen a
/// 32 bits sin signo con [_m32], y las multiplicaciones se hacen por mitades
/// de 16 bits ([imul32]) para que nunca dependan del tamaño del entero.
library;

const int _m32 = 0xFFFFFFFF;

/// Orden canónico de las 27 letras (JR-18, paso 4): a–n, ñ, o–z.
const List<String> alfabeto = [
  'a', 'b', 'c', 'd', 'e', 'f', 'g', 'h', 'i', 'j', 'k', 'l', 'm', 'n', //
  'ñ', 'o', 'p', 'q', 'r', 's', 't', 'u', 'v', 'w', 'x', 'y', 'z',
];

/// Semilla guardada en la partida (campo `semilla` de la sección 3.4).
class Semilla {
  /// Hora del servidor de la escritura anterior, en milisegundos truncados
  /// hacia abajo (`Timestamp.millisecondsSinceEpoch` ya trunca).
  final int ultimaEscrituraMs;

  /// Valor de `seq` antes de la transición.
  final int seq;

  const Semilla({required this.ultimaEscrituraMs, required this.seq});
}

/// Multiplicación de 32 bits equivalente a `Math.imul` de JavaScript, pero
/// devolviendo el resultado sin signo.
int imul32(int a, int b) {
  a &= _m32;
  b &= _m32;
  final ah = (a >> 16) & 0xFFFF;
  final al = a & 0xFFFF;
  final bh = (b >> 16) & 0xFFFF;
  final bl = b & 0xFFFF;
  final alto = ((ah * bl + al * bh) & 0xFFFF) << 16;
  return (al * bl + alto) & _m32;
}

/// JR-18, pasos 1 y 2: `seed32 = (t mod 2^32) XOR (seq × 0x9E3779B9 mod 2^32)`.
int seed32(Semilla semilla) {
  if (semilla.ultimaEscrituraMs < 0 || semilla.seq < 0) {
    throw ArgumentError('La semilla no puede tener valores negativos.');
  }
  final t = semilla.ultimaEscrituraMs & _m32;
  final s = imul32(semilla.seq, 0x9E3779B9);
  return (t ^ s) & _m32;
}

/// JR-18, paso 3: generador mulberry32. Cada llamada a [siguiente] devuelve un
/// entero sin signo de 32 bits.
class Mulberry32 {
  int _estado;

  Mulberry32(int semilla32) : _estado = semilla32 & _m32;

  int siguiente() {
    _estado = (_estado + 0x6D2B79F5) & _m32;
    var t = imul32(_estado ^ (_estado >> 15), 1 | _estado);
    t = ((t + imul32(t ^ (t >> 7), 61 | t)) & _m32) ^ t;
    return (t ^ (t >> 14)) & _m32;
  }
}

/// Ordena las letras viables según [alfabeto] y descarta repetidas.
/// Lanza [ArgumentError] si alguna no pertenece al alfabeto.
List<String> ordenarViables(Iterable<String> viables) {
  final conjunto = viables.toSet();
  for (final letra in conjunto) {
    if (!alfabeto.contains(letra)) {
      throw ArgumentError.value(letra, 'viables', 'no es una de las 27 letras');
    }
  }
  return [for (final letra in alfabeto) if (conjunto.contains(letra)) letra];
}

/// JR-18, paso 5: las opciones de letra para JR-02.
///
/// Fisher–Yates parcial sobre las letras viables ordenadas: en el paso i
/// (de 0 a 3) se intercambia la posición i con la i + (r mod (n − i)), donde r
/// es la siguiente salida del generador. Si hay menos de 4 viables se ofrecen
/// todas; si no hay ninguna, devuelve una lista vacía y la partida termina por
/// puntos (JR-14).
List<String> opcionesDeLetra(Semilla semilla, Iterable<String> viables) {
  final lista = ordenarViables(viables);
  final n = lista.length;
  final k = n < 4 ? n : 4;
  final generador = Mulberry32(seed32(semilla));
  for (var i = 0; i < k; i++) {
    final r = generador.siguiente();
    final j = i + (r % (n - i));
    final temporal = lista[i];
    lista[i] = lista[j];
    lista[j] = temporal;
  }
  return lista.sublist(0, k);
}

/// JR-18, paso 6: la letra de respaldo de JR-07, en la posición r mod n de las
/// viables ordenadas, con la primera salida del generador. Devuelve `null` si
/// no hay letras viables (la partida termina por puntos, JR-14).
String? letraDeRespaldo(Semilla semilla, Iterable<String> viables) {
  final lista = ordenarViables(viables);
  if (lista.isEmpty) return null;
  final r = Mulberry32(seed32(semilla)).siguiente();
  return lista[r % lista.length];
}
