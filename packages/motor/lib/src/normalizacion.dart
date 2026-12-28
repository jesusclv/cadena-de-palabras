/// JR-03: la única función de normalización del proyecto.
///
/// La usan la app (al validar lo que escribe el jugador) y la herramienta de
/// preparación de diccionarios (RF-38). Nadie más debe escribir otra.
library;

/// Letras permitidas después de normalizar (JR-04 b): a–z y ñ.
const int _a = 0x61; // a
const int _z = 0x7A; // z
const int _n = 0x6E; // n
const int _enie = 0xF1; // ñ

/// Marcas combinables aceptadas.
const int _acentoAgudo = 0x0301; // ´  combinable
const int _dieresis = 0x0308; // ¨  combinable
const int _tilde = 0x0303; // ~  combinable

/// Vocales precompuestas (ya en minúscula) con acento agudo o diéresis,
/// y la vocal base a la que se convierten.
const Map<int, int> _vocalesPrecompuestas = {
  0xE1: 0x61, // á → a
  0xE9: 0x65, // é → e
  0xED: 0x69, // í → i
  0xF3: 0x6F, // ó → o
  0xFA: 0x75, // ú → u
  0xE4: 0x61, // ä → a
  0xEB: 0x65, // ë → e
  0xEF: 0x69, // ï → i
  0xF6: 0x6F, // ö → o
  0xFC: 0x75, // ü → u
};

const Set<int> _vocales = {0x61, 0x65, 0x69, 0x6F, 0x75}; // a e i o u

/// Normaliza una entrada según JR-03.
///
/// 1. Quita los espacios al inicio y al final y pasa todo a minúsculas.
/// 2. Las vocales con acento agudo o diéresis, sean precompuestas (á) o letra
///    más marca combinable (a + U+0301), pasan a su vocal base.
/// 3. n + tilde combinable (U+0303) se convierte en ñ. La ñ se conserva.
///
/// Devuelve `null` si después de esos pasos queda cualquier carácter fuera de
/// a–z y ñ (espacios intermedios, números, signos, otros acentos, emojis), o si
/// no queda ningún carácter. La longitud mínima (JR-04 a) se revisa aparte.
String? normalizar(String entrada) {
  final texto = entrada.trim().toLowerCase();
  if (texto.isEmpty) return null;

  final salida = <int>[];
  for (final codigo in texto.runes) {
    if ((codigo >= _a && codigo <= _z) || codigo == _enie) {
      salida.add(codigo);
      continue;
    }

    final base = _vocalesPrecompuestas[codigo];
    if (base != null) {
      salida.add(base);
      continue;
    }

    if (codigo == _acentoAgudo || codigo == _dieresis) {
      // La marca debe seguir a una vocal; se descarta y la vocal queda base.
      if (salida.isEmpty || !_vocales.contains(salida.last)) return null;
      continue;
    }

    if (codigo == _tilde) {
      // Solo n + tilde es válido: se convierte en ñ.
      if (salida.isEmpty || salida.last != _n) return null;
      salida[salida.length - 1] = _enie;
      continue;
    }

    return null;
  }

  return String.fromCharCodes(salida);
}
