import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import { DiccionarioCompacto } from "../src/shared/diccionario";

interface Vectores {
  version: number;
  cantidad: number;
  porInicial: Record<string, number>;
  /** Nivel de frecuencia de cada palabra, o null si no está. */
  palabras: Record<string, number | null>;
}

// dist/test → raíz del repositorio
const raiz = resolve(__dirname, "../../..");
const vectores = JSON.parse(
  readFileSync(resolve(raiz, "test_vectors/diccionario.json"), "utf8"),
) as Vectores;
const bytes = readFileSync(resolve(raiz, "assets/diccionario/diccionario.bin"));

test("RNF-19: lee el diccionario versionado igual que Dart", () => {
  const diccionario = new DiccionarioCompacto(bytes);
  assert.equal(diccionario.version, vectores.version);
  assert.equal(diccionario.cantidad, vectores.cantidad);
  assert.equal(Object.keys(vectores.porInicial).length, 27);
  for (const [letra, cuantas] of Object.entries(vectores.porInicial)) {
    assert.equal(diccionario.contarPorInicial(letra), cuantas, letra);
  }
  assert.ok(Object.keys(vectores.palabras).length >= 100);
  for (const [palabra, nivel] of Object.entries(vectores.palabras)) {
    assert.equal(diccionario.nivelDe(palabra), nivel, palabra);
    assert.equal(diccionario.contiene(palabra), nivel !== null, palabra);
  }
});

test("lee una vista que no empieza en una posición múltiplo de 4", () => {
  const corrido = new Uint8Array(bytes.length + 1);
  corrido.set(bytes, 1);
  const vista = new DiccionarioCompacto(corrido.subarray(1));
  assert.equal(vista.contiene("casa"), true);
});

test("rechaza otra firma, otro formato y archivos dañados", () => {
  const comunes = readFileSync(resolve(raiz, "assets/diccionario/comunes.bin"));
  assert.throws(() => new DiccionarioCompacto(comunes), /CDPD/);
  assert.throws(() => new DiccionarioCompacto(new Uint8Array(3)), /CDPD/);
  assert.throws(() => new DiccionarioCompacto(bytes.subarray(0, 30)), /incompleto/);
  assert.throws(() => new DiccionarioCompacto(bytes.subarray(0, bytes.length - 1)), /tamaño/);
  const otroFormato = Uint8Array.from(bytes);
  otroFormato[4] = 99;
  assert.throws(() => new DiccionarioCompacto(otroFormato), /desconocida/);
});

test("contarPorInicial solo admite una letra", () => {
  assert.throws(() => new DiccionarioCompacto(bytes).contarPorInicial("ab"), RangeError);
});
