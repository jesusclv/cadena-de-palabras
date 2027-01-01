/**
 * Borra los reportes vencidos (RF-41). Firestore solo los borra solo con el plan
 * Blaze, así que lo hace el administrador con un comando.
 */

/** Los reportes se conservan 90 días, también si la cuenta ya no existe. */
export const DIAS_DE_LOS_REPORTES = 90;

const POR_LOTE = 300;
const DIA = 24 * 60 * 60 * 1000;

export interface Acceso {
  proyecto: string;
  token: string;
  /** Otra dirección solo para el emulador. */
  servidor?: string;
}

export interface Resultado {
  vencidos: number;
  borrados: number;
}

/**
 * Cuenta los reportes con 90 días o más en `ahora` y, si `borrar` es verdadero,
 * los borra. Se puede repetir si se corta a la mitad.
 */
export async function reportesVencidos(
  acceso: Acceso,
  { ahora, borrar }: { ahora: Date; borrar: boolean },
): Promise<Resultado> {
  const servidor = acceso.servidor ?? "https://firestore.googleapis.com";
  const base = `${servidor}/v1/projects/${acceso.proyecto}/databases/(default)/documents`;
  const pedir = async (accion: string, cuerpo: object): Promise<unknown> => {
    const respuesta = await fetch(`${base}:${accion}`, {
      method: "POST",
      headers: { authorization: `Bearer ${acceso.token}`, "content-type": "application/json" },
      body: JSON.stringify(cuerpo),
    });
    if (!respuesta.ok) throw new Error(`Firestore respondió ${respuesta.status}: ${await respuesta.text()}`);
    return respuesta.json();
  };

  const limite = new Date(ahora.getTime() - DIAS_DE_LOS_REPORTES * DIA).toISOString();
  const resultado = { vencidos: 0, borrados: 0 };
  let despuesDe: { fecha: unknown; nombre: string } | undefined;
  for (;;) {
    const filas = (await pedir("runQuery", {
      structuredQuery: {
        select: { fields: [{ fieldPath: "creado" }] },
        from: [{ collectionId: "reportes" }],
        where: {
          fieldFilter: { field: { fieldPath: "creado" }, op: "LESS_THAN_OR_EQUAL", value: { timestampValue: limite } },
        },
        orderBy: [{ field: { fieldPath: "creado" } }, { field: { fieldPath: "__name__" } }],
        ...(despuesDe && {
          startAt: { values: [despuesDe.fecha, { referenceValue: despuesDe.nombre }], before: false },
        }),
        limit: POR_LOTE,
      },
    })) as { document?: { name: string; fields: { creado: unknown } } }[];
    const vencidos = filas.flatMap(({ document }) => (document ? [document] : []));
    const ultimo = vencidos.at(-1);
    if (!ultimo) return resultado;
    resultado.vencidos += vencidos.length;
    if (borrar) {
      await pedir("commit", { writes: vencidos.map(({ name }) => ({ delete: name })) });
      resultado.borrados += vencidos.length;
    }
    despuesDe = { fecha: ultimo.fields.creado, nombre: ultimo.name };
  }
}
