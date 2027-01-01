// Borra los reportes de 90 días o más (RF-41). Ejecútalo una vez por semana.
//
//   (cd functions && npm run build) && node tools/borrar_reportes_vencidos.mjs            solo los cuenta
//   (cd functions && npm run build) && node tools/borrar_reportes_vencidos.mjs --borrar   los borra
//
// Usa la sesión de `npx firebase login`, sin guardar ninguna clave en el
// repositorio. El proyecto sale de android/app/google-services.json.

import { existsSync, readFileSync } from "node:fs";
import { createRequire } from "node:module";

const raiz = new URL("../", import.meta.url);
const require = createRequire(new URL("functions/package.json", raiz));

function terminar(mensaje) {
  console.error(mensaje);
  process.exit(1);
}

const argumentos = process.argv.slice(2);
const desconocido = argumentos.find((a) => a !== "--borrar");
if (desconocido) terminar(`No conozco la opción ${desconocido}. La única es --borrar.`);
const borrar = argumentos.includes("--borrar");

const compilado = new URL("functions/dist/src/admin/reportes.js", raiz);
if (!existsSync(compilado)) terminar("Falta compilar: (cd functions && npm install && npm run build)");
const { reportesVencidos } = require(compilado.pathname.replaceAll("%20", " "));

const servicios = new URL("android/app/google-services.json", raiz);
if (!existsSync(servicios)) terminar("Falta android/app/google-services.json, de la consola de Firebase.");
const proyecto = JSON.parse(readFileSync(servicios, "utf8")).project_info.project_id;

// Partes internas de firebase-tools: por eso su versión está fija en package.json.
const { getGlobalDefaultAccount } = require("firebase-tools/lib/auth");
const { requireAuth } = require("firebase-tools/lib/requireAuth");
const { getAccessToken } = require("firebase-tools/lib/apiv2");
const sesion = getGlobalDefaultAccount();
if (!sesion) terminar("Primero inicia sesión: (cd functions && npx firebase login)");
await requireAuth({ ...sesion });

const { vencidos, borrados } = await reportesVencidos(
  { proyecto, token: await getAccessToken() },
  { ahora: new Date(), borrar },
);
console.log(`Reportes de 90 días o más: ${vencidos}. Borrados: ${borrados}.`);
if (vencidos > borrados) console.log("Para borrarlos, repite el comando con --borrar.");
