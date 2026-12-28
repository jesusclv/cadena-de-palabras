// Genera test_vectors/jr18.json con la implementación de referencia en TypeScript.
//
// Uso (desde la raíz del repositorio):
//   (cd functions && npm install && npm run build)
//   node tools/generar_vectores_jr18.mjs
//
// Después de regenerar, las pruebas de Dart (packages/motor) deben pasar contra
// los vectores nuevos antes de integrar cualquier cambio a JR-18.

import { writeFileSync } from "node:fs";
import { dirname, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import {
  ALFABETO,
  letraDeRespaldo,
  mulberry32,
  opcionesDeLetra,
  seed32,
} from "../functions/dist/src/shared/jr18.js";

const raiz = resolve(dirname(fileURLToPath(import.meta.url)), "..");

const todas = [...ALFABETO];
const sinSalto = todas.filter((l) => l !== "ñ" && l !== "x");

const definiciones = [
  ["semilla en cero, todas las letras", 0, 0, todas],
  ["t = 1, seq = 1", 1, 1, todas],
  ["hora realista de 2026, seq inicial", 1798408644863, 0, todas],
  ["hora realista de 2026, seq 7", 1798408644863, 7, todas],
  ["hora realista, sin ñ ni x viables", 1798408712345, 23, sinSalto],
  ["t justo debajo de 2^32", 4294967295, 3, todas],
  ["t exactamente 2^32", 4294967296, 3, todas],
  ["t mayor a 2^41", 2199023255552 + 123, 59, todas],
  ["t igual al máximo entero seguro de JavaScript", 9007199254740991, 2, todas],
  ["seq grande (2^31 − 1)", 1798408644863, 2147483647, todas],
  ["seq máximo de 32 bits", 1798408644863, 4294967295, todas],
  ["viables desordenadas y repetidas", 1798408650000, 12, ["z", "m", "b", "m", "ñ", "a"]],
  ["exactamente 4 viables, con ñ", 1798408660000, 31, ["a", "e", "ñ", "z"]],
  ["solo 2 viables", 1798408670000, 40, ["q", "b"]],
  ["una sola viable", 1798408680000, 41, ["k"]],
  ["sin letras viables", 1798408690000, 42, []],
  ["muchas jugadas seguidas (seq 1000)", 1798409000000, 1000, sinSalto],
];

const casos = definiciones.map(([nota, ultimaEscrituraMs, seq, viables]) => {
  const semilla = { ultimaEscrituraMs, seq };
  const s = seed32(semilla);
  const siguiente = mulberry32(s);
  return {
    nota,
    semilla,
    seed32: s,
    primerasSalidas: Array.from({ length: 5 }, () => siguiente()),
    viables,
    opciones: opcionesDeLetra(semilla, viables),
    respaldo: letraDeRespaldo(semilla, viables),
  };
});

const salida = {
  descripcion:
    "RNF-19: vectores compartidos de JR-18. Generados por tools/generar_vectores_jr18.mjs; " +
    "no editar a mano. Dart y TypeScript deben reproducir cada valor exactamente.",
  casos,
};

const ruta = resolve(raiz, "test_vectors/jr18.json");
writeFileSync(ruta, JSON.stringify(salida, null, 2) + "\n", "utf8");
console.log(`Escribí ${casos.length} casos en ${ruta}`);
