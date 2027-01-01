# Cadena de Palabras

Juego móvil de palabras, multijugador, por turnos y contra reloj. Flutter + Firebase.
Acepta palabras en español e inglés; la interfaz sigue el idioma del teléfono.
Un solo desarrollador. Primero Android; iOS después (I5).
El nombre es definitivo. Identificador en Android e iOS: `com.jesuscalva.cadenadepalabras`. No los cambies.

## Fuente de verdad

`docs/especificacion.md` (versión 0.17) define reglas, requerimientos, ciclo de vida y
riesgos. Antes de implementar algo, lee la sección que le toca. Cada regla y requerimiento
tiene un ID (JR-xx reglas del juego, RF-xx funcionales, RNF-xx no funcionales, R-xx riesgos):
cítalo en el código, en las pruebas y en los mensajes de commit.

Si una tarea exige cambiar una regla o un requerimiento, o la especificación es ambigua,
**detente y pregunta**. No reinterpretes la especificación por tu cuenta.

## Estructura

Todo vive en este repositorio. La raíz es la app Flutter.

- `lib/`, `test/`, `android/`, `ios/`, `pubspec.yaml`: la app Flutter (creada con `flutter create`).
- `packages/motor/`: motor del juego en **Dart puro** (RNF-18). Prohibido importar Flutter o Firebase aquí.
  La app lo usa como dependencia local: `motor: { path: packages/motor }` en el `pubspec.yaml` de la raíz.
- `functions/`: Cloud Functions en TypeScript. `src/shared/` contiene lógica que debe coincidir con el motor.
- `firestore.rules`, `firebase.json`: reglas de Firestore y configuración de Firebase. Las pruebas de las reglas están en `functions/test/reglas/` (RNF-09).
- `paginas/`: términos, privacidad y borrar la cuenta, en español e inglés, para Firebase Hosting. **No se publican hasta que el desarrollador apruebe los textos.** Describen lo que hace la app:
  si cambia qué se guarda o por cuánto tiempo, cámbialas también.
- `test_vectors/`: casos de prueba compartidos entre Dart y TypeScript (RNF-19, RNF-20).
- `tools/`: herramientas de desarrollo (generador de vectores, borrado de reportes vencidos).
- `tools/diccionario/`: preparación del diccionario (RF-38): la herramienta, las listas propias de palabras y nombres, las listas
  de exclusión y `fuentes.json`, con la versión y la suma de verificación de cada descarga.
- `tools/diccionario/fuentes/`: descargas originales. Git la ignora; solo se versiona el resultado final.
- `assets/diccionario/`: resultado de la herramienta: el diccionario completo compacto y la lista común del bot y las pistas.
  No se edita a mano.
- `assets/licencias/`: textos de licencia que la app debe mostrar completos, como el de SCOWL (RNF-12).
- `lib/l10n/`: textos de la interfaz en archivos ARB. `flutter pub get` genera ahí las clases de Dart, que git ignora.
- `tools/diccionario/candidatas.txt`: palabras frecuentes que faltan, para que las revise el desarrollador. La herramienta no lo lee:
  **ninguna palabra de Google Books Ngram entra al diccionario sin su revisión.**
- `docs/especificacion.md`: la especificación.
- `docs/fuentes_diccionario.md`: fuentes elegidas para el diccionario y sus motivos.
- `docs/licencias_diccionario.md`: licencias y textos de atribución (RNF-12). La app los muestra con `LicenseRegistry`.
- `.github/workflows/ci.yml`: integración continua.

No crees carpetas fuera de esta estructura sin preguntar.

## Comandos

```bash
# Motor (Dart)
cd packages/motor && dart pub get && dart analyze --fatal-infos && dart test

# Código compartido (TypeScript)
cd functions && npm install && npm test

# Reglas de Firestore, en el emulador. Necesita Java: en la Mac del desarrollador, el de Android Studio
export JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home" PATH="/Applications/Android Studio.app/Contents/jbr/Contents/Home/bin:$PATH"
cd functions && npm run test:reglas

# Herramienta del diccionario (Dart)
cd tools/diccionario && dart pub get && dart analyze --fatal-infos && dart test

# App (Flutter), desde la raíz
flutter pub get && flutter analyze && flutter test

# Regenerar el diccionario (si cambian las listas o las fuentes; necesita las descargas de tools/diccionario/fuentes/)
(cd tools/diccionario && dart run bin/preparar.dart)

# Regenerar el filtro de apodos (si cambian las listas de exclusión; no necesita descargas)
(cd tools/diccionario && dart run bin/apodos.dart)

# Contar los reportes vencidos; con --borrar, los borra (RF-41). Una vez por semana
(cd functions && npm run build) && node tools/borrar_reportes_vencidos.mjs

# Resumir de nuevo Google Books Ngram (solo si cambia esa descarga) y listar palabras candidatas para revisión
(cd tools/diccionario && dart run bin/ngram.dart && dart run bin/candidatas.dart)

# Simular partidas contra el bot, y el truco de dejarle los finales con menos palabras (solo si cambian la configuración o la lista común)
(cd tools/diccionario && dart run bin/simular_bot.dart)

# Regenerar vectores de JR-18 (solo si cambia el algoritmo, en Dart y TS a la vez)
(cd functions && npm run build) && node tools/generar_vectores_jr18.mjs
```

Una tarea no está terminada hasta que estos comandos pasan sin errores ni advertencias.

## Reglas que no tienen excepción

- **Normalización (JR-03):** existe una sola función, `normalizar()` en
  `packages/motor/lib/src/normalizacion.dart`. La app y la herramienta de diccionarios la usan. No escribas otra.
- **Longitud mínima (JR-04 a):** el valor vive solo en `longitudMinima` (`packages/motor/lib/src/diccionario.dart`), y es 1. La usan la
  validación y la herramienta de RF-38. Una palabra de 1 o 2 letras solo entra al diccionario si está en `tools/diccionario/propias/cortas.txt`,
  revisada por el desarrollador. El bot y las pistas usan palabras de `longitudMinimaComun` letras o más: 3.
- **Bot y pistas (JR-15, JR-16):** solo usan la lista común, nunca el diccionario completo. Ninguna palabra nueva entra a la lista común sin
  revisar que no le moleste a un niño (`exclusiones/infantiles.txt`), y cada letra conserva 60 o más, salvo la ñ.
- **Dificultad (JR-07, JR-09, JR-16):** todos los valores (etapas, tiempos, mínimo de palabras y tasas del bot) viven solo en
  `packages/motor/lib/src/configuracion.dart`. No los escribas en otra parte.
- **JR-18:** `packages/motor/lib/src/jr18.dart` y `functions/src/shared/jr18.ts` deben dar resultados
  idénticos. Si cambias uno, cambias el otro y regeneras `test_vectors/jr18.json`. Nunca edites ese JSON a mano.
- **Formato del diccionario (RNF-19):** `packages/motor/lib/src/diccionario_compacto.dart` y `functions/src/shared/diccionario.ts` deben leer
  lo mismo. Si cambias uno, cambias el otro y regeneras el diccionario, que también escribe `test_vectors/diccionario.json`. Nunca edites ese JSON a mano.
- **Enteros de 32 bits en Dart:** reduce con `& 0xFFFFFFFF` y multiplica con `imul32`. Nunca uses `Random` de `dart:math` para nada que deba coincidir con el servidor.
- **Hora del servidor:** milisegundos truncados hacia abajo. En TypeScript, `Math.floor(ts.toMillis())`.
- **Firestore:** cada escritura sube `seq` en 1 y guarda `ultimaEscritura == request.time` (JR-17, RF-36).
  Límites de tiempo sin traslape: acción si `request.time < límite + margen`, vencimiento si `>=` (JR-10, JR-02, JR-19).
  Cada jugada: máximo 1 escritura y 2 lecturas (RNF-07).
- **Cada regla de Firestore** tiene pruebas en el emulador, incluidas las que deben rechazar (RNF-09).
- **Apodos (RF-02):** la lista básica, los avatares y la versión de los términos están en `lib/perfil/` y en `firestore.rules`. Si cambias unos, cambia los otros;
  `test/apodo_test.dart` lo comprueba. Los casos compartidos están en `test_vectors/apodos.json`.
- **Textos visibles:** siempre en archivos ARB, en español e inglés. Nada de cadenas escritas en el código (RNF-15).
  `test/textos_test.dart` lo comprueba; un texto que el jugador nunca ve lleva `// no-visible: motivo` en su misma línea.
- **Diccionario en memoria:** nunca como `Set<String>`; lista ordenada en un bloque de bytes con búsqueda binaria (RNF-03).
- **Licencias:** no agregues una lista de palabras o de frecuencias sin que el usuario confirme su licencia (R-03, RNF-12).
- **Secretos:** no los leas, no los escribas en el código y no los subas al repositorio.
- **El bot se llama Leo** en los textos que ve el jugador; nunca «bot». Siempre aparece identificado como jugador automático, con el icono de robot
  junto a su nombre (JR-16). En el código y los documentos sigue siendo «bot».

## Convenciones

- Código, comentarios, nombres y documentación en español, como el código existente.
- Commits con Conventional Commits, citando el ID: `feat(motor): validación de palabra (JR-04)`.
- Ramas cortas por tarea; `main` siempre debe pasar la integración continua.
- Cada función nueva del motor llega con pruebas. Cobertura del motor: 80 % o más (RNF-18).
- En la app, Material se importa con package:material_ui/material_ui.dart; package:flutter/material.dart está obsoleto desde Flutter 3.47.
- Los iconos son de Hugeicons, versión gratuita (paquete `hugeicons`, licencia MIT): `HugeIcon(icon: HugeIcons.strokeRounded…)`. No uses `Icons` de Material.
  La única excepción es el logotipo del botón de Google (`lib/cuenta/boton_google.dart`), que exige su guía de marca.

## Estado actual (incremento I0)

Hecho:
- Normalización JR-03 con 45 casos (`test_vectors/normalizacion.json`). Solo acepta acento agudo y diéresis; el grave y el circunflejo se rechazan.
- Algoritmo JR-18 en Dart y TypeScript con 17 vectores compartidos.
- Sin puntos ni límite de palabras desde la versión 0.13 (JR-13 eliminada, JR-14): gana quien conserve vidas.
- Validación de palabra (JR-04, JR-05) y siguiente letra (JR-06, JR-07) en el motor. Consultan el diccionario por la interfaz
  `Diccionario`. Las pruebas del motor usan uno falso en memoria, en `packages/motor/test/apoyo/`.
- Diccionario compacto (RNF-03): `DiccionarioCompacto` y `ListaComun` en `packages/motor/lib/src/diccionario_compacto.dart`.
- Herramienta de RF-38 en `tools/diccionario/`, con `assets/diccionario/` generado: 649,360 palabras (9.1 MB) y lista común
  de 38,597 (0.5 MB). TypeScript lee el mismo archivo (`functions/src/shared/diccionario.ts`). El desarrollador revisó
  las listas de exclusión el 28 de diciembre de 2026 (PR #5). Falta que revise `tools/diccionario/candidatas.txt`; su
  sección 5 bis (Caribe y Centroamérica) no entra al diccionario hasta que la confirmen testers de esas regiones.
- Partida local (JR-09 a JR-12, JR-14, RF-14) en `packages/motor/lib/src/partida.dart`: `Partida` es inmutable y recibe la hora en cada
  acción; el motor nunca lee el reloj. El margen de JR-10 es configurable (0 s contra el bot).
- Dificultad progresiva (JR-06, JR-07, JR-09): 1, 2 o hasta 3 letras y menos tiempo según las palabras de la partida. No hay niveles ni
  pantalla para elegirlos: el botón de inicio abre la partida. Las 15 palabras de JR-07 se cuentan en la lista común (`ListaComun`);
  TypeScript todavía no la lee, y la necesitará para arbitrar en línea (RF-39).
- Bot (JR-16, RF-14) en `packages/motor/lib/src/bot.dart`: decide la jugada y cuánto esperar; la app pone el temporizador. Mejora en
  cada etapa. Según `tools/diccionario/bin/simular_bot.dart`, un jugador promedio le gana el 50 % de las veces, y la partida mediana
  dura 24 palabras (3.6 minutos).
- Base de la app: idioma según el teléfono (RF-28, RF-30) en `lib/idioma.dart`, textos en ARB (RNF-15) y Android 8.0 como mínimo (RNF-16).
- Carga del diccionario (RF-25) en `lib/diccionario/carga_diccionario.dart`, después del primer cuadro y con reintento. El APK guarda
  los `.bin` sin comprimir (`noCompress`): en el emulador, la pausa de la interfaz bajó de 127 a 35 ms.
- Licencias (RNF-12) en `lib/licencias/licencias.dart`, con `LicenseRegistry`; se abren desde la pantalla de inicio.
- Inicio de sesión con Google (RF-01, RF-03, RF-08) en `lib/cuenta/`: `Sesion` no conoce Firebase; `AutenticacionFirebase` sí. Las
  pruebas usan `AutenticacionFalsa`. Los datos del proyecto están en `android/app/google-services.json`, que git ignora: sin ese archivo
  la app compila y se juega contra el bot, pero no se puede iniciar sesión. Probado en un Galaxy A17 el
  31 de diciembre de 2026: entrar, cancelar, cerrar sesión e intentarlo sin internet. La sesión sigue al reabrir la app.
- Registro para jugar en línea (RF-02, RF-42) en `lib/perfil/`: edad, términos, apodo y avatar. `Perfiles` no conoce Firestore;
  `PerfilesFirestore` sí. La base está en Querétaro (`northamerica-south1`), con las reglas subidas el
  31 de diciembre de 2026. Falta probarlo en el teléfono y publicar las páginas; antes, el desarrollador define con un abogado el nombre y
  el domicilio del responsable.
- Partida contra el bot (RF-14, RF-15, RF-16, RF-10, JR-16) en `lib/partida/`: `ControladorPartida` une el motor y el bot con el
  reloj. Al pasar a segundo plano o apagar la pantalla se detiene `RelojPartida`, y la partida sigue con «Continuar»; en línea no
  habrá pausa (JR-12). El teclado se queda abierto durante el turno del bot, sin aceptar texto. Las pruebas usan `package:clock`.
- H0 en un teléfono real, el 28 de diciembre de 2026: Samsung Galaxy A17 (SM-A175F, Android 16, 4 GB de RAM), versión final. Dos
  partidas completas contra el bot fácil. Arranque en frío: 0.5 a 0.8 s, y 1.5 s el primero tras instalar (RNF-01: 3 s). Carga del
  diccionario: 0.9 ms en 5 de 6 arranques y 71 ms en el otro (RNF-02: 2 s). Memoria que suma: 6 MB en 5 de 6 y 36 MB en el otro
  (RNF-03: 40 MB), medida con la memoria residente del proceso, no con DevTools. App completa: 130 a 160 MB (PSS).
- COCOMO recalibrado al cerrar I0 (sección 7.7): 9 horas reales del desarrollador, de revisión y decisión, y 3,150 líneas de producción.
- Verificado el 31 de diciembre de 2026 en la computadora del desarrollador (Dart 3.14.4, Node 26):
  motor 166 de 166, herramienta 84 de 84, `npm test` 24 de 24, reglas 17 de 17 y app 101 de 101.

Configuración inicial (hecha el 27 de diciembre de 2026):
- `.gitignore` de la raíz: ignora `functions/node_modules/`, `functions/dist/`, `.claude/settings.local.json` y `CLAUDE.local.md`.
- `.github/workflows/ci.yml`: trabajo `app` con `flutter pub get`, `flutter analyze` y `flutter test`. El análisis de la raíz
  excluye `packages/**` y `tools/**`: cada paquete tiene su propio trabajo.
- Todos los comandos de la sección Comandos pasan sin errores ni advertencias.

Siguiente, en este orden:
1. Cerrar los pendientes del diccionario: candidatas y mexicanismos (sección 11 de `docs/fuentes_diccionario.md`).
2. I1, multijugador en vivo (sección 6.2). Empieza por las cuentas (RF-01 a RF-04, RF-41, RF-42). Al cerrarlo se vuelve a recalibrar COCOMO con las horas reales (sección 7.7).

No hay partida entre dos personas en un mismo teléfono: RF-12 se eliminó el 28 de diciembre de 2026. No la propongas de nuevo.
Tampoco hay invitaciones por enlace, WhatsApp ni botón para compartir: RF-07 se eliminó el 31 de diciembre de 2026. El crecimiento es orgánico.
El invitado juega solo contra el bot; para jugar en línea hay que iniciar sesión (RF-01).
No se publica en Google Play ninguna versión con inicio de sesión antes de RF-04, ni se abre el juego en línea antes de RF-41 y RF-42 (sección 6.2).
**Antes de abrir el juego en línea hay que actualizar la política de privacidad** (`paginas/`) con las partidas, los retos y las notificaciones, y subir `versionTerminos`. También antes de incluir anuncios (I2).
Antes de cualquier tarea que necesite el plan Blaze de Firebase, avísale al desarrollador y dile los límites de gasto (R-10).

Criterio para cerrar I0 (hito H0): partida contra el bot completa en un teléfono real,
diccionario medido (memoria y tiempo de carga), licencias registradas.
