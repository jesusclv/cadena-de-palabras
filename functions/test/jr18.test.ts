import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import {
  letraDeRespaldo,
  mulberry32,
  opcionesDeLetra,
  seed32,
  type Semilla,
} from "../src/shared/jr18";

interface Caso {
  nota: string;
  semilla: Semilla;
  seed32: number;
  primerasSalidas: number[];
  viables: string[];
  opciones: string[];
  respaldo: string | null;
}

// dist/test → raíz del repositorio → test_vectors
const ruta = resolve(__dirname, "../../../test_vectors/jr18.json");
const { casos } = JSON.parse(readFileSync(ruta, "utf8")) as { casos: Caso[] };

test("hay vectores compartidos de JR-18", () => {
  assert.ok(casos.length >= 10);
});

for (const caso of casos) {
  test(`JR-18: ${caso.nota}`, () => {
    assert.equal(seed32(caso.semilla), caso.seed32, "seed32");
    const siguiente = mulberry32(caso.seed32);
    const salidas = caso.primerasSalidas.map(() => siguiente());
    assert.deepEqual(salidas, caso.primerasSalidas, "mulberry32");
    assert.deepEqual(opcionesDeLetra(caso.semilla, caso.viables), caso.opciones, "opciones");
    assert.equal(letraDeRespaldo(caso.semilla, caso.viables), caso.respaldo, "respaldo");
  });
}

test("rechaza letras fuera del alfabeto", () => {
  assert.throws(() => opcionesDeLetra({ ultimaEscrituraMs: 1, seq: 1 }, ["á"]), RangeError);
});

test("rechaza semillas negativas o no enteras", () => {
  assert.throws(() => seed32({ ultimaEscrituraMs: -1, seq: 0 }), RangeError);
  assert.throws(() => seed32({ ultimaEscrituraMs: 1.5, seq: 0 }), RangeError);
});
