/**
 * Lectura del diccionario compacto (RNF-03, RNF-19) para el arbitraje (RF-18).
 *
 * Debe dar exactamente el mismo resultado que `DiccionarioCompacto`, en
 * `packages/motor/lib/src/diccionario_compacto.dart`, donde está descrito el
 * formato. Los dos leen `assets/diccionario/diccionario.bin` y pasan los casos
 * de `test_vectors/diccionario.json`.
 */

/** Versión del formato que lee este archivo. Es la misma que en Dart. */
export const FORMATO_COMPACTO = 2;

const FIRMA = "CDPD";
const TAMANO_CABECERA = 16;

/** Diccionario completo, leído del formato compacto. */
export class DiccionarioCompacto {
  /** Versión del diccionario, que se guarda en cada partida (RF-26). */
  readonly version: number;
  /** Número de palabras. */
  readonly cantidad: number;

  private readonly datos: DataView;
  private readonly inicioLetras: number;
  private readonly finLetras: number;

  /** Lee el diccionario sin copiar `bytes`. Lanza un error si están dañados. */
  constructor(private readonly bytes: Uint8Array) {
    if (
      bytes.length < TAMANO_CABECERA + 4 ||
      String.fromCharCode(...bytes.subarray(0, 4)) !== FIRMA
    ) {
      throw new Error(`No es un archivo ${FIRMA}`);
    }
    this.datos = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength);
    const formato = this.datos.getUint32(4, true);
    if (formato !== FORMATO_COMPACTO) {
      throw new Error(`Versión de formato desconocida: ${formato}`);
    }
    this.version = this.datos.getUint32(8, true);
    this.cantidad = this.datos.getUint32(12, true);
    this.inicioLetras = TAMANO_CABECERA + 4 * (this.cantidad + 1);
    if (this.inicioLetras > bytes.length) {
      throw new Error("El archivo está incompleto");
    }
    this.finLetras = this.posicion(this.cantidad);
    if (this.finLetras + this.cantidad !== bytes.length) {
      throw new Error("El tamaño del archivo no coincide");
    }
  }

  /** Indica si `palabra`, ya normalizada (JR-03), está en el diccionario. */
  contiene(palabra: string): boolean {
    return this.nivelDe(palabra) !== null;
  }

  /** El nivel de frecuencia de `palabra`, de 0 a 255, o null si no está. */
  nivelDe(palabra: string): number | null {
    const codigos = codigosDe(palabra);
    const indice = this.primeraDesde(codigos);
    return indice < this.cantidad && this.comparar(indice, codigos) === 0
      ? this.bytes[this.finLetras + indice]!
      : null;
  }

  /** Cuántas palabras empiezan con `letra`: dos búsquedas binarias (JR-07). */
  contarPorInicial(letra: string): number {
    if (letra.length !== 1) {
      throw new RangeError(`"${letra}" debe ser una sola letra`);
    }
    const codigo = letra.charCodeAt(0);
    return this.primeraDesde([codigo + 1]) - this.primeraDesde([codigo]);
  }

  private posicion(indice: number): number {
    return this.inicioLetras + this.datos.getUint32(TAMANO_CABECERA + 4 * indice, true);
  }

  /** Búsqueda binaria: índice de la primera palabra mayor o igual a `codigos`. */
  private primeraDesde(codigos: readonly number[]): number {
    let bajo = 0;
    let alto = this.cantidad;
    while (bajo < alto) {
      const medio = (bajo + alto) >>> 1;
      if (this.comparar(medio, codigos) < 0) {
        bajo = medio + 1;
      } else {
        alto = medio;
      }
    }
    return bajo;
  }

  private comparar(indice: number, codigos: readonly number[]): number {
    const inicio = this.posicion(indice);
    const largo = this.posicion(indice + 1) - inicio;
    for (let i = 0; i < largo && i < codigos.length; i++) {
      const diferencia = this.bytes[inicio + i]! - codigos[i]!;
      if (diferencia !== 0) return diferencia;
    }
    return largo - codigos.length;
  }
}

/** Unidades UTF-16, como `codeUnits` en Dart. */
function codigosDe(texto: string): number[] {
  return Array.from({ length: texto.length }, (_, i) => texto.charCodeAt(i));
}
