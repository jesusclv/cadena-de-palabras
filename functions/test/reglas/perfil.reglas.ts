import { after, before, beforeEach, test } from "node:test";
import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
  type RulesTestEnvironment,
} from "@firebase/rules-unit-testing";
import {
  collection,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  serverTimestamp,
  setDoc,
  setLogLevel,
  Timestamp,
  updateDoc,
  writeBatch,
  type Firestore,
} from "firebase/firestore";

// RF-02, RF-42 y RNF-09: términos, apodo y avatar. `npm run test:reglas`.

// dist/test/reglas → raíz del repositorio
const raiz = resolve(__dirname, "../../../..");
const { casos } = JSON.parse(readFileSync(resolve(raiz, "test_vectors/apodos.json"), "utf8")) as {
  casos: { apodo: string; reglas: boolean }[];
};

let entorno: RulesTestEnvironment;

before(async () => {
  setLogLevel("silent"); // Los rechazos esperados no son ruido útil.
  entorno = await initializeTestEnvironment({
    projectId: "demo-cadena",
    firestore: { rules: readFileSync(resolve(raiz, "firestore.rules"), "utf8") },
  });
});
beforeEach(() => entorno.clearFirestore());
after(() => entorno.cleanup());

const de = (uid: string) => entorno.authenticatedContext(uid).firestore() as unknown as Firestore;
const sinSesion = () => entorno.unauthenticatedContext().firestore() as unknown as Firestore;

const aceptar = (base: Firestore, uid: string, version = "1", datos: object = { fecha: serverTimestamp() }) =>
  setDoc(doc(base, `cuentas/${uid}/aceptaciones/${version}`), datos);

/** Crea el perfil como lo hace la app: los dos documentos a la vez. */
function crear(base: Firestore, uid: string, apodo: string, cambios: object = {}) {
  const clave = apodo.toLowerCase();
  const lote = writeBatch(base);
  lote.set(doc(base, `jugadores/${uid}`), { apodo, clave, avatar: "gato", creado: serverTimestamp(), ...cambios });
  lote.set(doc(base, `apodos/${clave}`), { uid });
  return lote.commit();
}

async function conPerfil(uid: string, apodo: string) {
  const base = de(uid);
  await assertSucceeds(aceptar(base, uid));
  await assertSucceeds(crear(base, uid, apodo));
  return base;
}

test("acepta los términos vigentes y guarda la hora del servidor", async () => {
  const ana = de("ana");
  await assertFails(aceptar(ana, "ana", "1", { fecha: Timestamp.fromMillis(0) }));
  await assertFails(aceptar(ana, "ana", "1", { fecha: serverTimestamp(), correo: "a@example.com" }));
  await assertFails(aceptar(ana, "ana", "1", {}));
  await assertFails(aceptar(ana, "ana", "2"));
  await assertSucceeds(aceptar(ana, "ana"));
});

test("nadie acepta por otro, ni ve, cambia o borra una aceptación", async () => {
  await assertFails(aceptar(de("beto"), "ana"));
  await assertFails(aceptar(sinSesion(), "ana"));
  const ana = de("ana");
  await assertSucceeds(aceptar(ana, "ana"));
  const ruta = "cuentas/ana/aceptaciones/1";
  await assertSucceeds(getDoc(doc(ana, ruta)));
  await assertFails(getDoc(doc(de("beto"), ruta)));
  await assertFails(aceptar(ana, "ana")); // La fecha original se conserva.
  await assertFails(deleteDoc(doc(ana, ruta)));
});

test("crea el perfil solo después de aceptar los términos", async () => {
  const ana = de("ana");
  await assertFails(crear(ana, "ana", "Lupita22"));
  await assertSucceeds(aceptar(ana, "ana"));
  await assertSucceeds(crear(ana, "ana", "Lupita22"));
});

test("el apodo es único, sin distinguir mayúsculas", async () => {
  await conPerfil("ana", "Lupita22");
  const beto = de("beto");
  await assertSucceeds(aceptar(beto, "beto"));
  await assertFails(crear(beto, "beto", "Lupita22"));
  await assertFails(crear(beto, "beto", "lupita22"));
  await assertFails(crear(beto, "beto", "LUPITA22"));
  await assertSucceeds(crear(beto, "beto", "Lupita23"));
});

test("la ñ distingue un apodo, pero su mayúscula no", async () => {
  await conPerfil("ana", "NIÑA_1");
  const beto = de("beto");
  await assertSucceeds(aceptar(beto, "beto"));
  await assertFails(crear(beto, "beto", "niña_1"));
  await assertSucceeds(crear(beto, "beto", "nina_1"));
});

test("dos cuentas que piden el mismo apodo a la vez: solo una lo obtiene", async () => {
  const [ana, beto] = [de("ana"), de("beto")];
  await Promise.all([aceptar(ana, "ana"), aceptar(beto, "beto")]);
  const intentos = await Promise.allSettled([crear(ana, "ana", "Rayo"), crear(beto, "beto", "rayo")]);
  const logrados = intentos.filter((i) => i.status === "fulfilled").length;
  if (logrados !== 1) throw new Error(`lo obtuvieron ${logrados}`);
});

test("el perfil y el apodo solo se crean juntos", async () => {
  const ana = de("ana");
  await assertSucceeds(aceptar(ana, "ana"));
  await assertFails(
    setDoc(doc(ana, "jugadores/ana"), { apodo: "Rayo", clave: "rayo", avatar: "gato", creado: serverTimestamp() }),
  );
  await assertFails(setDoc(doc(ana, "apodos/rayo"), { uid: "ana" }));
  // El apodo reservado debe ser el del perfil.
  const lote = writeBatch(ana);
  lote.set(doc(ana, "jugadores/ana"), { apodo: "Rayo", clave: "rayo", avatar: "gato", creado: serverTimestamp() });
  lote.set(doc(ana, "apodos/trueno"), { uid: "ana" });
  await assertFails(lote.commit());
});

test("nadie crea el perfil de otro ni reserva apodos de más", async () => {
  const ana = await conPerfil("ana", "Rayo");
  await assertSucceeds(aceptar(de("beto"), "beto"));
  await assertFails(crear(ana, "beto", "Trueno"));
  await assertFails(crear(sinSesion(), "beto", "Trueno"));
  await assertFails(setDoc(doc(ana, "apodos/trueno"), { uid: "ana" }));
  await assertFails(crear(ana, "ana", "Trueno"));
});

test("rechaza datos de más, de menos o falsos", async () => {
  const ana = de("ana");
  await assertSucceeds(aceptar(ana, "ana"));
  await assertFails(crear(ana, "ana", "Rayo", { correo: "a@example.com" })); // RNF-11
  await assertFails(crear(ana, "ana", "Rayo", { avatar: "dragon" }));
  await assertFails(crear(ana, "ana", "Rayo", { avatar: 1 }));
  await assertFails(crear(ana, "ana", "Rayo", { creado: Timestamp.fromMillis(0) }));
  await assertFails(crear(ana, "ana", "Rayo", { clave: "otro" }));
  await assertFails(crear(ana, "ana", "Rayo", { apodo: 7 }));
  const lote = writeBatch(ana);
  lote.set(doc(ana, "jugadores/ana"), { apodo: "Rayo", clave: "rayo", creado: serverTimestamp() });
  lote.set(doc(ana, "apodos/rayo"), { uid: "ana" });
  await assertFails(lote.commit());
  await assertSucceeds(crear(ana, "ana", "Rayo"));
});

test("el apodo y el avatar no se cambian ni se borran", async () => {
  const ana = await conPerfil("ana", "Rayo");
  await assertFails(updateDoc(doc(ana, "jugadores/ana"), { avatar: "panda" }));
  await assertFails(updateDoc(doc(ana, "jugadores/ana"), { apodo: "RAYO" }));
  await assertFails(deleteDoc(doc(ana, "jugadores/ana")));
  await assertFails(deleteDoc(doc(ana, "apodos/rayo")));
  await assertFails(setDoc(doc(de("beto"), "apodos/rayo"), { uid: "beto" }));
});

test("con sesión se busca un apodo exacto; nadie pide listas", async () => {
  const ana = await conPerfil("ana", "Rayo");
  const beto = de("beto");
  await assertSucceeds(getDoc(doc(beto, "apodos/rayo")));
  await assertSucceeds(getDoc(doc(beto, "apodos/nadie")));
  await assertSucceeds(getDoc(doc(beto, "jugadores/ana")));
  for (const ruta of ["apodos/rayo", "jugadores/ana"]) await assertFails(getDoc(doc(sinSesion(), ruta)));
  for (const lista of ["apodos", "jugadores", "cuentas/ana/aceptaciones"]) {
    await assertFails(getDocs(collection(ana, lista)));
  }
});

test("lo que no tiene regla está prohibido", async () => {
  const ana = de("ana");
  await assertFails(getDoc(doc(ana, "otra/cosa")));
  await assertFails(setDoc(doc(ana, "otra/cosa"), { a: 1 }));
  await assertFails(setDoc(doc(ana, "cuentas/ana"), { a: 1 }));
});

// Los mismos casos que prueba la app (test/apodo_test.dart).
test("acepta y rechaza los apodos de test_vectors/apodos.json", async () => {
  if (casos.length < 20) throw new Error("faltan casos");
  for (const [i, { apodo, reglas }] of casos.entries()) {
    if (apodo === "" || apodo.includes("/")) continue; // No pueden ser el nombre de un documento.
    const uid = `jugador${i}`;
    await assertSucceeds(aceptar(de(uid), uid));
    const intento = crear(de(uid), uid, apodo);
    await (reglas ? assertSucceeds(intento) : assertFails(intento)).catch((error) => {
      throw new Error(`«${apodo}» debía ${reglas ? "aceptarse" : "rechazarse"}: ${error}`);
    });
  }
});
