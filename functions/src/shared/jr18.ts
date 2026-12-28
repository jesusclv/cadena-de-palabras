/**
 * JR-18: algoritmo determinista para las opciones de letra (JR-02) y la letra
 * de respaldo (JR-07).
 *
 * Debe dar exactamente el mismo resultado que
 * `packages/motor/lib/src/jr18.dart`. Cualquier cambio se hace en los dos
 * archivos y se regeneran los vectores compartidos (`test_vectors/jr18.json`).
 */

/** Orden canónico de las 27 letras (JR-18, paso 4): a–n, ñ, o–z. */
export const ALFABETO: readonly string[] = [
  "a", "b", "c", "d", "e", "f", "g", "h", "i", "j", "k", "l", "m", "n",
  "ñ", "o", "p", "q", "r", "s", "t", "u", "v", "w", "x", "y", "z",
];

/** Semilla guardada en la partida (campo `semilla` de la sección 3.4). */
export interface Semilla {
  /**
   * Hora del servidor de la escritura anterior, en milisegundos truncados
   * hacia abajo. Con firebase-admin: `Math.floor(timestamp.toMillis())`.
   */
  ultimaEscrituraMs: number;
  /** Valor de `seq` antes de la transición. */
  seq: number;
}

/** JR-18, pasos 1 y 2: `seed32 = (t mod 2^32) XOR (seq × 0x9E3779B9 mod 2^32)`. */
export function seed32(semilla: Semilla): number {
  const { ultimaEscrituraMs, seq } = semilla;
  if (
    !Number.isSafeInteger(ultimaEscrituraMs) || ultimaEscrituraMs < 0 ||
    !Number.isSafeInteger(seq) || seq < 0
  ) {
    throw new RangeError("La semilla debe tener enteros no negativos.");
  }
  const t = ultimaEscrituraMs % 4294967296;
  return (t ^ Math.imul(seq, 0x9e3779b9)) >>> 0;
}

/** JR-18, paso 3: generador mulberry32 que devuelve enteros sin signo de 32 bits. */
export function mulberry32(semilla32: number): () => number {
  let estado = semilla32 >>> 0;
  return () => {
    estado = (estado + 0x6d2b79f5) >>> 0;
    let t = Math.imul(estado ^ (estado >>> 15), 1 | estado);
    t = ((t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t) >>> 0;
    return (t ^ (t >>> 14)) >>> 0;
  };
}

/** Ordena las letras viables según ALFABETO y descarta repetidas. */
export function ordenarViables(viables: Iterable<string>): string[] {
  const conjunto = new Set(viables);
  for (const letra of conjunto) {
    if (!ALFABETO.includes(letra)) {
      throw new RangeError(`"${letra}" no es una de las 27 letras`);
    }
  }
  return ALFABETO.filter((letra) => conjunto.has(letra));
}

/** JR-18, paso 5: las opciones de letra para JR-02 (Fisher–Yates parcial). */
export function opcionesDeLetra(semilla: Semilla, viables: Iterable<string>): string[] {
  const lista = ordenarViables(viables);
  const n = lista.length;
  const k = Math.min(n, 4);
  const siguiente = mulberry32(seed32(semilla));
  for (let i = 0; i < k; i++) {
    const r = siguiente();
    const j = i + (r % (n - i));
    const temporal = lista[i]!;
    lista[i] = lista[j]!;
    lista[j] = temporal;
  }
  return lista.slice(0, k);
}

/** JR-18, paso 6: la letra de respaldo de JR-07, o null si no hay viables. */
export function letraDeRespaldo(semilla: Semilla, viables: Iterable<string>): string | null {
  const lista = ordenarViables(viables);
  if (lista.length === 0) return null;
  const r = mulberry32(seed32(semilla))();
  return lista[r % lista.length]!;
}
