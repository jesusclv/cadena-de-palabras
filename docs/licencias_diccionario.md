# Licencias del diccionario

Registro de RNF-12: qué fuentes usa el diccionario, con qué licencia y qué texto debe mostrar la app.
Los motivos de cada elección están en [fuentes_diccionario.md](fuentes_diccionario.md).

La app muestra estos textos en su pantalla de licencias, con `LicenseRegistry` de Flutter (`lib/licencias/licencias.dart`).
El aviso de SCOWL y los textos de INE, frecuencia y cortesía están en `lib/l10n/`, en español e inglés; si cambia uno aquí, cambia también ahí.
La versión, la fecha y la suma de verificación de cada descarga están en `tools/diccionario/fuentes.json`.

**No agregues una fuente al diccionario sin registrarla aquí y sin que el desarrollador confirme su licencia (R-03).**

| Fuente | Se usa para | Licencia | Dónde se declara | Atribución |
| --- | --- | --- | --- | --- |
| Wikidata, lexemas | Palabras en español | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | [Wikidata:Licensing](https://www.wikidata.org/wiki/Wikidata:Licensing) | Por cortesía |
| SCOWL, tamaño 70 | Palabras en inglés | Permisiva, tipo MIT | [Copyright de la versión 2020.12.07](https://github.com/en-wl/wordlist/blob/rel-2020.12.07/scowl/Copyright) | **Obligatoria** |
| INE, nombres de residentes en España | Nombres en español | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/deed.es) | [Aviso legal del INE](https://ine.es/dyngs/AYU/es/index.htm?cid=125) | **Obligatoria** |
| SSA, nombres de EE. UU. | Nombres en inglés | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | [Ficha en data.gov](https://catalog.data.gov/dataset/baby-names-from-social-security-card-applications-national-data) | Por cortesía |
| Google Books Ngram v3, español (2020-02-17) | Frecuencia en español y palabras candidatas | [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/) | [Página de descarga](http://storage.googleapis.com/books/ngrams/books/20200217/spa/spa-1-ngrams_exports.html) | **Obligatoria** |
| `orgtre/google-books-ngram-frequency` | Frecuencia en inglés | [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/) | [Último párrafo del README](https://github.com/orgtre/google-books-ngram-frequency/blob/e20471c15a758be3362b16d07870b34df4f7ccc3/README.md#limitations-and-known-problems) | **Obligatoria** |
| Lista propia | Palabras y nombres faltantes | Del proyecto | Este repositorio | No aplica |

El repositorio de `orgtre` no tiene un archivo LICENSE separado: la licencia solo consta en ese párrafo. El enlace
apunta a un commit fijo para que la declaración siga visible aunque el README cambie.

## Textos para la app

### SCOWL

Copiar **completo** el archivo `Copyright` incluido en la versión descargada, sin traducirlo ni resumirlo.
Está en `assets/licencias/scowl.txt`; una prueba comprueba que no cambie.

La licencia de Geoff Kuenning, incluida en ese archivo, pide marcar las versiones modificadas. La app muestra este aviso
separado del texto original:

> Esta app usa una versión modificada de SCOWL: la lista se filtró y se unió a otras fuentes.

En inglés: "This app uses a modified version of SCOWL: the list was filtered and merged with other sources."

### INE

> Nombres: elaboración propia con datos extraídos del sitio web del INE: www.ine.es. Datos al 1 de enero de 2025.
> Licencia CC BY 4.0: https://creativecommons.org/licenses/by/4.0/
> Se seleccionaron los nombres más frecuentes y se unieron a otras listas. El INE no participa en esta app ni la respalda.

### Frecuencia de palabras

> Español: basado en Google Books Ngram Viewer (http://books.google.com/ngrams), versión 20200217, años 2010 a 2019.
> Inglés: basado en "Google Books n-gram frequency lists", de orgtre
> (https://github.com/orgtre/google-books-ngram-frequency), con datos de Google Books Ngram Viewer.
> Licencia de ambos, CC BY 3.0: https://creativecommons.org/licenses/by/3.0/
> Las listas se filtraron y se dividieron en niveles.

### Por cortesía

> Palabras en español: Wikidata (https://www.wikidata.org), CC0 1.0.
> Nombres en inglés: Social Security Administration de EE. UU. (https://www.ssa.gov/oact/babynames/), CC0 1.0.
