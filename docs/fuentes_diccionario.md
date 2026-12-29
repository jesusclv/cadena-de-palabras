# Fuentes para el diccionario

Investigación para el paso 1 de I0 (RF-38, RNF-12, R-03). Consultado el 27 de diciembre de 2026.
**Estado: combinación aprobada el 27 de diciembre de 2026.** Las decisiones están en la sección 10 y el registro de
licencias, en [licencias_diccionario.md](licencias_diccionario.md).

## 1. Combinación aprobada

| Categoría | Fuente | Licencia | Compartir igual | Obligación |
| --- | --- | --- | --- | --- |
| Palabras en español | Wikidata, lexemas en español, más una lista propia de faltantes | CC0 1.0 | No | Ninguna |
| Palabras en inglés | SCOWL / ESDB, tamaño 70 | Permisiva, tipo MIT | No | Incluir el aviso de copyright |
| Nombres en español | INE (España) | CC BY 4.0 | No | Citar la fuente y la fecha |
| Nombres en inglés | SSA (EE. UU.) | CC0 1.0 | No | Ninguna |
| Frecuencia | Google Books Ngram v3: en español, los datos originales; en inglés, la lista limpia de `orgtre` | CC BY 3.0 | No | Atribución, licencia e indicar los cambios |

Con esta combinación, la app puede llevar anuncios y ser de código cerrado, y no hay que publicar el diccionario.
Basta con mostrar las licencias en la app (`LicenseRegistry` de Flutter) y registrarlas en el repositorio.

**El punto débil es el español.** Wikidata cubrió 141 de 150 palabras de prueba, pero 5 de las 9 que faltan son de uso
común en México, el público principal. Con los nombres pasa algo parecido (sección 5). Una lista propia cubre los dos huecos.

## 2. Qué obligan a hacer las licencias

Todas las de esta tabla permiten uso comercial, también en una app con anuncios.

| Licencia | Con el diccionario | Con la app |
| --- | --- | --- |
| Dominio público, CC0 | Nada | Nada |
| Permisiva (MIT, BSD, SCOWL) | Conservar el aviso de copyright | Mostrar el aviso |
| CC BY | Atribuir, enlazar la licencia, indicar los cambios | Mostrar la atribución. No aplicar DRM que impida ejercer la licencia |
| ⚠️ **CC BY-SA** | El diccionario que mezcle esos datos debe publicarse bajo CC BY-SA: cualquiera podría copiarlo, incluso un competidor | El código no queda afectado si el diccionario es un archivo de datos separado. Misma restricción de DRM |
| ⚠️ **MPL 1.1** | Todo archivo que contenga parte de la lista queda bajo MPL. Hay que publicar la versión modificada en forma editable y documentar los cambios | El código puede seguir cerrado. La app debe decir dónde está esa versión |
| ⚠️ **LGPL, LGPLLR** | Publicar la lista modificada bajo la misma licencia | Permitir que el usuario modifique la lista y la use con la app, y la ingeniería inversa para depurar esos cambios. Difícil de cumplir en una tienda de apps |
| ⛔ **GPL, AGPL** | Publicarlo bajo la misma licencia | Riesgo de que toda la app deba publicarse con su código bajo GPL |

**Mezclar contagia.** RF-38 genera un solo diccionario con la unión de todas las listas. Si una es CC BY-SA o MPL,
la condición alcanza al archivo completo. Separarlo en varios archivos lo evitaría, pero cambia RF-38.

Esto es una lectura técnica de las licencias, no asesoría legal.

## 3. Palabras en español

| Fuente | Licencia | Uso comercial | Obligaciones | Palabras (aprox.) | Calidad |
| --- | --- | --- | --- | --- | --- |
| **[Wikidata, lexemas](https://www.wikidata.org/wiki/Wikidata:Lexicographical_data)** | [CC0 1.0](https://www.wikidata.org/wiki/Wikidata:Licensing) | Sí | Ninguna | 597,000 formas: 473,000 de verbos, 75,000 de sustantivos, 49,000 de adjetivos | Buena. Conjugaciones completas y plurales. Faltan mexicanismos |
| [Letterpress, `es.txt`](https://github.com/lorenbrichter/Words) | CC0 1.0 | Sí, según su licencia | Ninguna | 636,000 | Dudosa: un solo commit, "Experimental Español" (2013), sin indicar de dónde salió |
| ⚠️ [RLA-ES](https://github.com/sbosio/rla-es) (LibreOffice, Firefox) | [A elegir: GPL 3+, LGPL 3+ o MPL 1.1+](https://github.com/sbosio/rla-es/blob/master/LICENSE.md) | Sí | **Compartir igual.** Con MPL 1.1, publicar la lista modificada | 57,000 raíces, que se expanden con reglas | Muy buena. Mantenida y con variantes regionales, incluida México |
| ⚠️ [UniMorph `spa`](https://github.com/unimorph/spa) | CC BY-SA 3.0 | Sí | **Compartir igual** | 1,196,000 formas (con repetidas) | Buena. Viene de Wiktionary |
| ⚠️ [FreeLing](https://github.com/TALP-UPC/FreeLing/blob/master/COPYING) | LGPLLR | Sí | **Compartir igual**, y permitir modificarla en la app | 555,000 formas | Muy buena, de origen académico |

**Recomendación: Wikidata más una lista propia.** Las cifras suman tres categorías, así que el total baja al quitar
acentos y repetidas.

Prueba de cobertura con 150 formas elegidas a mano (plurales, conjugaciones, vocabulario cotidiano y mexicanismos):

- Encontró 141 (94 %), como *comieron*, *hablábamos*, *lápices*, *chamarra*, *alberca*, *nopales* y *quesadillas*.
- Faltaron *chapulines*, *ejotes*, *guajolote*, *jitomates*, *popotes*, *llaveros*, *saltamontes*, *cancioncita* y *dámelo*.
- Es una muestra pequeña: sirve para orientar, no para garantizar la calidad.

Cómo completar lo que falta sin comprometer la licencia:

1. Escribir una lista propia de mexicanismos y palabras cotidianas.
2. Buscar palabras frecuentes en Google Ngram que no estén en Wikidata y revisarlas a mano.
3. Seguir con los reportes de los jugadores (RF-21).

**Plan B: RLA-ES bajo MPL 1.1**, si la cobertura no alcanza. A cambio, habría que publicar el diccionario.

No recomiendo Letterpress en español. El autor sí la liberó, pero si copió la lista de otra fuente, su CC0 no
elimina los derechos de esa fuente. El paquete `an-array-of-spanish-words` (MIT) es esta misma lista.

## 4. Palabras en inglés

| Fuente | Licencia | Uso comercial | Obligaciones | Palabras (aprox.) | Calidad |
| --- | --- | --- | --- | --- | --- |
| **[SCOWL / ESDB](https://github.com/en-wl/wordlist)** | [Permisiva, tipo MIT](https://github.com/en-wl/wordlist/blob/v2/Copyright) | Sí, permite vender | Incluir el aviso | 138,000 hasta el tamaño 70; 282,000 hasta el 80 | Excelente. Con plurales y conjugaciones, y ordenada por nivel de rareza |
| [ENABLE](https://github.com/dolph/dictionary) | [Dominio público](https://metadata.ftp-master.debian.org/changelogs/main/s/scowl/stable_copyright) | Sí, menciona a los diseñadores de juegos | Ninguna | 173,000 | Muy buena para juegos, con palabras raras. Sin actualizar |
| [12dicts, `2of12inf`](http://wordlist.aspell.net/12dicts-readme/) | Permisiva (por AGID) | Sí | Incluir los avisos de AGID | 82,000 | Muy buena. Solo palabras comunes, inglés de EE. UU. |
| [Letterpress, `en.txt`](https://github.com/lorenbrichter/Words) | CC0 1.0 | Sí | Ninguna | 275,000 (estimado por tamaño) | Buena. "Basada libremente" en otras listas que no nombra |
| [Wikidata, lexemas](https://www.wikidata.org/wiki/Wikidata:Lexicographical_data) | CC0 1.0 | Sí | Ninguna | 169,000 formas | Buena, menos revisada que SCOWL |

**Recomendación: SCOWL, tamaño 70.** Contiene las palabras de la mayoría de los diccionarios. El tamaño 80 agrega
palabras válidas en Scrabble que casi nadie usa: rechazaría menos, pero aceptaría más rarezas (R-12).

- Los conteos son de la versión 2020.12.07 y no incluyen sus listas de nombres. La versión actual puede variar.
- Hasta el tamaño 80 y sin la variante australiana, basta con un aviso. Por encima de 80 se suma el de UKACD.
- La preparación debe descartar abreviaturas y posesivos (*dog's*).

## 5. Nombres de pila

La sección 3.3 solo admite nombres de pila, sin países ni ciudades.

| Fuente | Idioma | Licencia | Uso comercial | Obligaciones | Nombres (aprox.) | Calidad |
| --- | --- | --- | --- | --- | --- | --- |
| **[INE, España](https://www.ine.es/uc/vPHgh7bV)** | Español | [CC BY 4.0](https://ine.es/dyngs/AYU/es/index.htm?cid=125) | Sí, expresamente | Citar al INE y la fecha de los datos; no sugerir que lo respalda | 63,440, con compuestos (datos de 2025) | Excelente. Oficial, anual y con frecuencia |
| [Argentina, RENAPER](https://datos.gob.ar/dataset/otros-nombres-personas-fisicas) | Español | CC BY 4.0 (por confirmar) | Sí | Atribución | Sin verificar | Buen complemento latinoamericano. Última modificación en 2017 |
| **[SSA, EE. UU.](https://catalog.data.gov/dataset/baby-names-from-social-security-card-applications-national-data)** | Inglés | CC0 1.0 | Sí | Ninguna | 100,000 | Excelente. Oficial, desde 1880 y con frecuencia. Incluye nombres hispanos |
| [Moby Names](https://www.gutenberg.org/ebooks/3201) | Inglés | Dominio público en EE. UU. | Sí | Ninguna | 4,900 femeninos y 3,900 masculinos | Aceptable. Lista de los años noventa, sin frecuencia |
| [ONS, Reino Unido](https://www.ons.gov.uk/peoplepopulationandcommunity/birthsdeathsandmarriages/livebirths/datasets/babynamesenglandandwalesbabynamesstatisticsgirls) | Inglés | Open Government Licence 3.0 | Sí | Atribución | Sin verificar | Muy buena. Oficial, y separada por año y sexo |
| [Wikidata, nombres](https://www.wikidata.org/wiki/Wikidata:Licensing) | Varios | CC0 1.0 | Sí | Ninguna | 102,000 en todos los idiomas; solo 1,900 marcados como español | Irregular |

**Recomendación: INE para español y SSA para inglés.**

- **Mínimo:** 1,000 personas acumuladas, para que los nombres muy raros no hagan válida casi cualquier combinación de letras.
- **Nombres compuestos:** el INE los incluye (*MARIA CARMEN*). Se separan, y cada parte suma las personas del nombre completo.
- **Acentos y ñ:** el INE quita los acentos, igual que JR-03, y conserva la ñ (*Begoña*, *Iñaki*). Los nombres con ç
  (*Llorenç*) no pasan JR-03.

### Comprobación del mínimo con el archivo del INE

El diccionario debe incluir *Lupita* (ejemplo de la sección 3.2), *Guadalupe*, *Itzel*, *Xóchitl* y *Ximena*. Personas
acumuladas en el INE, con datos al 1 de enero de 2025:

| Nombre | Personas | ¿Llega a 1,000? |
| --- | --- | --- |
| Guadalupe | 31,773 | Sí |
| Ximena | 3,764 | Sí |
| Itzel | 589 | No |
| Lupita | 28 | No |
| Xóchitl | 27 | No |

**Con la SSA, los cinco pasan el mínimo.** Solo en la SSA (nacimientos de 1880 a 2025), *Lupita* suma 5,770 personas; *Guadalupe*, 91,997;
*Itzel*, 21,431; *Xóchitl*, 6,116, y *Ximena*, 39,669. La lista propia sigue haciendo falta: de los nombres nahuas y mayas
revisados, la mayoría no llega (*Eréndira*, 817), y casi ningún diminutivo (*Lalo*, *Beto*, *Memo*).

**Bajar el mínimo no lo resuelve:**

| Mínimo | Nombres del INE que entran | Qué se gana |
| --- | --- | --- |
| 1,000 | 2,243 | *Guadalupe* y *Ximena* |
| 500 | 3,256 | *Itzel*, y unos 1,000 nombres más, casi todos poco usados en México |
| 20 | 21,125 | *Lupita* y *Xóchitl*, con todos los nombres raros |

Además, *Cuauhtémoc*, *Citlali* y *Eréndira* no aparecen en el INE, así que ningún mínimo los incluiría.

**Ajuste aprobado:** se mantiene el mínimo de 1,000 sumando el INE y la SSA, y se agrega una lista propia de nombres
mexicanos y diminutivos que entra sin mínimo. Una prueba obligatoria fallará si falta alguno de los cinco nombres.

## 6. Frecuencia, para el bot y las pistas (JR-15, JR-16)

| Fuente | Idiomas | Licencia | Uso comercial | Obligaciones | Palabras (aprox.) | Calidad |
| --- | --- | --- | --- | --- | --- | --- |
| **[`orgtre/google-books-ngram-frequency`](https://github.com/orgtre/google-books-ngram-frequency)** | Ambos | CC BY 3.0 | Sí | Atribución e indicar los cambios | 10,000 por idioma | Muy buena. Revisada a mano, sin nombres de persona, libros de 2010 a 2019 |
| [Google Books Ngram v3](https://storage.googleapis.com/books/ngrams/books/datasetsv3.html) | Ambos | [CC BY 3.0](http://storage.googleapis.com/books/ngrams/books/20200217/spa/spa-1-ngrams_exports.html) | Sí | Atribución e indicar los cambios | Millones, sin limpiar | Corpus enorme (159,000 millones de palabras en español), con errores de escaneo |
| [SCOWL, por tamaños](https://github.com/en-wl/wordlist) | Inglés | Permisiva, tipo MIT | Sí | Incluir el aviso | 50,000 hasta el tamaño 35 | Muy buena. Da niveles, no un orden exacto |
| [12dicts, `2+2+3frq`](http://wordlist.aspell.net/12dicts-readme/) | Inglés | Permisiva (por AGID) | Sí | Incluir los avisos de AGID | 34,000 en 21 niveles | Muy buena |
| ⚠️ [FrequencyWords](https://github.com/hermitdave/FrequencyWords) (subtítulos) | Ambos | CC BY-SA 4.0 | Sí | **Compartir igual** | 50,000 por idioma, o más | Buena. Lenguaje hablado, con ruido |
| ⚠️ [wordfreq](https://github.com/rspeer/wordfreq) | Ambos | Datos: CC BY-SA 4.0. Código: Apache 2.0 | Sí | **Compartir igual**. Su autora rechaza convertirlo a una lista simple | Sin verificar | Muy buena. Combina varias fuentes |
| ⚠️ [OpenSLR 21](https://www.openslr.org/21/) (noticias) | Español | CC BY-SA 3.0 | Sí | **Compartir igual** | Sin verificar | Aceptable, sin limpiar |

**Recomendación: las listas de `orgtre` en ambos idiomas.** Usar la misma fuente hace comparables los tres niveles.

- Con 10,000 palabras por idioma, cada nivel del bot tendría unas 3,000 por idioma, o menos después de filtrar.
  Letras como la ñ, la k o la w pueden quedarse con pocas. Si no alcanzan, se genera una lista más larga desde Google Ngram.
- El vocabulario viene de libros, así que es algo más formal que el del habla cotidiana.
- RF-38 exige que esta lista sea un subconjunto del diccionario: las palabras que no estén en él se descartan.
- Excluye casi todos los nombres de persona, así que el bot no los usaría. Conserva países, que se descartan al cruzarla con el diccionario.

## 7. Fuentes descartadas

| Fuente | Motivo |
| --- | --- |
| [Leipzig Corpora Collection](https://wortschatz.uni-leipzig.de/en/usage) | CC BY-NC: prohíbe el uso comercial. Wiktionary la cita como CC BY |
| [`miko3k/verbos`](https://github.com/miko3k/verbos) | CC BY-NC-SA 3.0, según su ficha en npm: prohíbe el uso comercial |
| [`diccionario-espanol-txt`](https://github.com/JorgeDuenasLerin/diccionario-espanol-txt) | Sin licencia. Copia el diccionario de la RAE desde su sitio |
| [`dwyl/english-words`](https://github.com/dwyl/english-words) | Contradictoria: declara dominio público, pero dice que el copyright es de otra empresa |
| [`name-dataset`](https://github.com/philipperemy/name-dataset) | Sale de la filtración de datos de 533 millones de cuentas de Facebook |
| SUBTLEX-ESP y SUBTLEX-US | No encontré una licencia clara que permita uso comercial |
| [Listas de Norvig](https://www.norvig.com/ngrams/) | La licencia MIT cubre el código; la de los datos no está clara |
| YAWL | No pude confirmar su licencia. ENABLE cubre lo mismo |

## 8. Textos de atribución

Están en [licencias_diccionario.md](licencias_diccionario.md). La app los mostrará con `LicenseRegistry` de Flutter.

## 9. Lo que no pude confirmar

- **Argentina:** el portal respondió con error. La licencia CC BY 4.0 aparece en los resultados de un buscador, no en la página.
- **Leipzig:** su servidor no respondió. La licencia CC BY-NC viene del extracto de su página de condiciones en un buscador.
- **SSA:** el CC0 consta en data.gov, el catálogo oficial del gobierno. El sitio de la SSA rechaza las descargas automáticas,
  así que hay que bajar el archivo desde un navegador. La cifra de nombres sale de un análisis de terceros.
- **Memoria y carga en un teléfono (RNF-02, RNF-03):** el archivo pesa 8.7 MB, pero falta medirlo en un teléfono real (H0).

## 10. Decisiones

Tomadas el 27 de diciembre de 2026:

| Tema | Decisión |
| --- | --- |
| Combinación de fuentes | Aprobada la de la sección 1 |
| Inglés | SCOWL, tamaño 70, versión 2020.12.07 |
| Pronombres pegados y diminutivos (*dámelo*, *cancioncita*) | La primera versión los rechaza si no están en las fuentes. Se revisa con los reportes (RF-21) |
| Nombres | Mínimo de 1,000 personas acumuladas entre el INE y la SSA, más una lista propia de nombres mexicanos y diminutivos sin mínimo. Deben estar *Lupita*, *Guadalupe*, *Itzel*, *Xóchitl* y *Ximena* |
| Herramienta | `tools/diccionario/`, con la lista propia y un archivo de fuentes con la versión y la suma de verificación de cada descarga |
| Descargas originales | `tools/diccionario/fuentes/`, ignorada por Git. Solo se versiona el diccionario compacto final |
| Resultado | `assets/diccionario/`, con el diccionario completo y la lista común. La CI prueba esos archivos |
| Groserías | El jugador puede usarlas; el bot y las pistas no. Una lista de exclusión las quita de la lista común |
| Insultos de odio | Una lista de exclusión los quita del diccionario completo |
| Frecuencia en español | Los datos originales de Google Books Ngram v3 sustituyen a la lista de 10,000 palabras de `orgtre`. Amplían la lista común a 30,000 palabras en español |
| Palabras candidatas | Las que Ngram usa mucho y faltan en el diccionario van a `tools/diccionario/candidatas.txt`. Ninguna entra sin la revisión del desarrollador |
| Bot y pistas sin palabras | Usan solo la lista común. Si se agota para una letra, al bot se le acaba el tiempo y la pista no se puede usar (JR-15, JR-16). Decidido el 28 de diciembre de 2026; antes usaban la palabra más frecuente del diccionario completo |
| Mínimo por letra | La lista común tiene al menos 60 palabras con cada letra, salvo la ñ. Lo que falta se agrega a mano en `propias/comunes.txt`. Cifra propuesta el 28 de diciembre de 2026 |
| Palabras de 1 y 2 letras | Solo las 112 de `propias/cortas.txt`, revisadas una por una. Decidido el 28 de diciembre de 2026 |
| Palabras que podrían molestarle a un niño (*muerte*, *guerra*, *cerveza*) | El jugador puede usarlas; el bot y las pistas no (`exclusiones/infantiles.txt`). Salieron de revisar la lista común completa. Decidido el 28 de diciembre de 2026 |
| Vocabulario sexual no grosero | Igual que las groserías: el jugador puede usarlo; el bot y las pistas no (`exclusiones/sexual.txt` y `sexual_verbos.txt`) |
| Temas delicados (*violación*, *suicidio*, *nazi*) | Igual que el vocabulario sexual: el jugador puede usarlos; el bot y las pistas no (`exclusiones/sensibles.txt` y `sensibles_verbos.txt`) |
| Palabras raras (*ños*, *ñor*, *ñas*) | El jugador puede usarlas; el bot y las pistas no (`exclusiones/raras.txt`). Decidido el 28 de diciembre de 2026 |
| Infinitivos con -se | Son la excepción a la regla de pronombres pegados: valen *acurrucar* y *acurrucarse*. Se aplica a los verbos que Wikidata registra con -se y a los verbos ya aceptados cuya forma con -se tiene 1,000 usos o más en Ngram |
| Participios | El femenino y los plurales se completan solo a partir de participios que ya están en Wikidata |
| Nombres propios en inglés | Días, meses, idiomas y nacionalidades (`propias/ingles.txt`). Países y ciudades siguen fuera |
| *Kike* y *Quique* | *Kike* queda excluido por ser un insulto antisemita en inglés; *Quique* se acepta |
| Licencias | `docs/licencias_diccionario.md` y `LicenseRegistry` en la app |

El desarrollador revisó las listas propias y de exclusión el 28 de diciembre de 2026.

## 11. Resultado

Generada el 28 de diciembre de 2026 con `tools/diccionario/bin/preparar.dart`.

| Aporte | Palabras nuevas |
| --- | --- |
| Wikidata | 497,374 |
| Participios completados: femenino y plurales | 6,431 |
| Lista propia: palabras y verbos irregulares | 1,547 |
| Lista propia: verbos regulares, ya conjugados | 18,824 |
| Infinitivos con -se de verbos ya aceptados | 1,679 |
| SCOWL | 111,572 |
| Lista propia: días, meses, idiomas y nacionalidades en inglés | 374 |
| Nombres del INE y la SSA | 11,425 |
| Lista propia: nombres | 199 |
| Quitadas por odio | −65 |
| **Diccionario** | **649,360** |

Cada fila cuenta solo lo que no estaba en las anteriores. El archivo pesa 9.1 MB: 0.7 MB menos que antes, porque ya no
guarda la frecuencia de cada palabra. La lista común tiene 38,597 palabras y pesa 0.5 MB.

Medido el 27 de diciembre de 2026 en la computadora del desarrollador. Los tiempos son del formato anterior:

| Medida | Resultado | Límite |
| --- | --- | --- |
| Tamaño de los dos archivos | 9.6 MB; 2.7 MB comprimidos (con el formato actual) | 40 MB en memoria (RNF-03); 8 MB comprimidos (sección 2.4) |
| Carga de los dos archivos, Dart compilado | 2 ms | 2 s (RNF-02) |
| Carga del diccionario completo en TypeScript | 2 ms | — |

En un Samsung Galaxy A17 la carga tardó 0.9 ms en 5 de 6 arranques y 71 ms en el otro (28 de diciembre de 2026), también con el formato anterior. Los lectores de Dart y de TypeScript dieron el mismo resultado en las 649,248 palabras (RNF-19).

### Cobertura

- **A Wikidata le falta vocabulario corriente.** De 3,159 palabras cotidianas probadas faltaban unas 180, entre el 5 y el 6 %
  (*nadar*, *lavar*, *payaso*). Ya están en la lista propia.
- **Candidatas:** con 10,000 apariciones o más en Ngram faltan 1,625 palabras que parecen válidas (*ignorante*, *tirano*, *ventanal*).
  Por debajo de ese mínimo hay decenas de miles más, con mucho ruido. `dart run bin/candidatas.dart <mínimo>` genera otra tanda.
- **Letras escasas:** por frecuencia, la lista común no tenía palabras con x, y tenía 57 con y y 41 con z. Se completaron a mano hasta pasar de
  60: hoy tiene 62 con k, 63 con y, 65 con x y 65 con z. Con ñ tiene 8, y basta: ninguna palabra del diccionario termina en ñ.
  La herramienta falla si otra letra baja de 60. Ese mínimo no cubre los inicios de 2 y 3 letras (JR-07): con *ia* hay 24 palabras en el
  diccionario y ninguna en la lista común. La fila `truco` de `dart run bin/simular_bot.dart` simula dejarle al bot esos inicios.

- **Verbos ausentes:** Wikidata no tiene algunos verbos, pronominales o no (*suicidar*, *supervisar*, *sonrojar*). De los que suman 1,000 usos
  o más en Ngram se agregaron 354 regulares y 11 irregulares. Otros 41 dudosos esperan revisión en `candidatas.txt`.
- **Pronombres separados:** de las 17,513 formas de Wikidata rechazadas por caracteres inválidos, 60 empiezan con *me*, *te*, *se*, *nos* u *os*:
  56 son de *endrogarse* (*me endrogo*) y 4, de refranes. Por eso *endrogar* va en la lista propia y no hay una regla para las demás.

### Pendiente

1. **Palabras candidatas:** las de `candidatas.txt` se revisan y se agregan en un PR posterior.
   - **Mexicanismos:** 681 en la sección 5, escritos a mano. Los revisa el desarrollador. Una prueba comprueba una lista mínima de 63,
     que ya están en el diccionario.
   - **Regionalismos del Caribe y Centroamérica:** 504 en la sección 5 bis, **pendientes de verificar**. No entran al diccionario hasta que
     los confirmen testers de esas regiones.
