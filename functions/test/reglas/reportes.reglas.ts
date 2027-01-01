import { after, before, beforeEach, test } from "node:test";
import assert from "node:assert/strict";
import { initializeTestEnvironment, type RulesTestEnvironment } from "@firebase/rules-unit-testing";
import { collection, doc, getDocs, Timestamp, writeBatch, type Firestore } from "firebase/firestore";
import { DIAS_DE_LOS_REPORTES, reportesVencidos, type Acceso } from "../../src/admin/reportes";

// RF-41: el comando que borra los reportes vencidos, contra el emulador.

const proyecto = "demo-cadena-reportes";
const acceso: Acceso = {
  proyecto,
  token: "owner", // El administrador, en el emulador.
  servidor: `http://${process.env.FIRESTORE_EMULATOR_HOST ?? "127.0.0.1:8080"}`,
};
const ahora = new Date("2027-06-01T12:00:00.000Z");
const limite = ahora.getTime() - DIAS_DE_LOS_REPORTES * 24 * 60 * 60 * 1000;

let entorno: RulesTestEnvironment;
before(async () => {
  entorno = await initializeTestEnvironment({ projectId: proyecto });
});
beforeEach(() => entorno.clearFirestore());
after(() => entorno.cleanup());

async function guardar(reportes: Record<string, number>) {
  await entorno.withSecurityRulesDisabled(async (contexto) => {
    const base = contexto.firestore() as unknown as Firestore;
    const lote = writeBatch(base);
    for (const [id, creado] of Object.entries(reportes)) {
      lote.set(doc(base, `reportes/${id}`), { creado: Timestamp.fromMillis(creado) });
    }
    lote.set(doc(base, "jugadores/ana"), { creado: Timestamp.fromMillis(0) });
    await lote.commit();
  });
}

async function quedan(nombre: string): Promise<string[]> {
  let ids: string[] = [];
  await entorno.withSecurityRulesDisabled(async (contexto) => {
    const base = contexto.firestore() as unknown as Firestore;
    ids = (await getDocs(collection(base, nombre))).docs.map((d) => d.id);
  });
  return ids;
}

test("borra solo los de 90 días o más, y nada de otras colecciones", async () => {
  await guardar({ viejo: 0, justo: limite, reciente: limite + 1, hoy: ahora.getTime() });
  assert.deepEqual(await reportesVencidos(acceso, { ahora, borrar: true }), { vencidos: 2, borrados: 2 });
  assert.deepEqual(await quedan("reportes"), ["hoy", "reciente"]);
  assert.deepEqual(await quedan("jugadores"), ["ana"]);
});

test("sin confirmar solo los cuenta", async () => {
  await guardar({ viejo: 0, reciente: limite + 1 });
  assert.deepEqual(await reportesVencidos(acceso, { ahora, borrar: false }), { vencidos: 1, borrados: 0 });
  assert.equal((await quedan("reportes")).length, 2);
});

test("funciona con más de un lote y se puede repetir", async () => {
  await guardar(Object.fromEntries(Array.from({ length: 450 }, (_, i) => [`r${i}`, i % 7])));
  assert.deepEqual(await reportesVencidos(acceso, { ahora, borrar: false }), { vencidos: 450, borrados: 0 });
  assert.deepEqual(await reportesVencidos(acceso, { ahora, borrar: true }), { vencidos: 450, borrados: 450 });
  assert.deepEqual(await reportesVencidos(acceso, { ahora, borrar: true }), { vencidos: 0, borrados: 0 });
});

test("sin permiso, falla en lugar de decir que no hay reportes", async () => {
  await guardar({ viejo: 0 });
  await assert.rejects(reportesVencidos({ ...acceso, token: "" }, { ahora, borrar: true }));
});
