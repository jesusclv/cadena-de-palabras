# Cadena de Palabras — Documento de Ingeniería de Software

8 dic 2026 · @Jesús

## 1. Introducción

*Cadena de Palabras* es un juego móvil de palabras, multijugador, por turnos y contra reloj, hecho en Flutter. Acepta palabras en español e inglés y su interfaz sigue el idioma del teléfono. Sale primero en Android y llega a iOS cuando los ingresos paguen la cuenta de Apple.

### 1.1 Propósito

Este documento fija qué se construye, en qué orden, cuánto esfuerzo cuesta y qué riesgos se vigilan. Es la referencia para aceptar o rechazar cambios de alcance y para medir el avance de cada incremento.

### 1.2 Alcance

| Incluido en la versión 1.0 | Fuera de la versión 1.0 |
| --- | --- |
| App Android publicada en Google Play | Versión web y de escritorio |
| Partidas en vivo de 2 jugadores contra reloj: contra un amigo, un rival al azar o un bot | Partidas de 3 o más jugadores |
| Cuenta de jugador con Google; retos a amigos por apodo | Chat entre jugadores e invitaciones por enlace o WhatsApp |
| Interfaz en español e inglés | Más idiomas de juego |
| Anuncios y compra para quitar anuncios | Suscripción "Pro" y tienda de cosméticos |
| Backend en Firebase | Servidor propio |

La versión iOS, las estadísticas y un modo asíncrono (24 horas por turno) son incrementos posteriores (sección 6).

### 1.3 Definiciones

| Término | Significado |
| --- | --- |
| Partida | Juego entre dos jugadores, de la primera palabra hasta que uno gana |
| Turno | Oportunidad de un jugador para escribir una palabra antes de que se acabe su tiempo |
| Inicio objetivo | Las 1, 2 o 3 letras con las que debe empezar la siguiente palabra (JR-06) |
| Invitado | Quien juega sin cuenta. Solo puede jugar contra el bot (RF-01) |
| Palabra válida | Palabra que cumple todas las reglas de la sección 3 |
| Normalización | Pasar a minúsculas y quitar acentos y diéresis, conservando la ñ |
| Diccionario | Unión de las listas de palabras en español, en inglés y de nombres propios |
| MVP | Producto mínimo viable: lo justo para publicar y aprender de jugadores reales |
| MoSCoW | Prioridad: Must (debe), Should (debería), Could (podría), Won't (no en esta versión) |
| KSLOC | Miles de líneas de código fuente entregadas |
| PM | Persona-mes: trabajo de una persona de tiempo completo durante un mes (152 horas en COCOMO II) |
| eCPM | Ingreso por cada mil anuncios mostrados |

### 1.4 Referencias

- ISO/IEC/IEEE 29148:2018, ingeniería de requerimientos (estructura de las secciones 2 a 5).
- Boehm et al., *Software Cost Estimation with COCOMO II*, 2000 (sección 7).
- [Requisitos de prueba de Google Play para cuentas personales nuevas](https://support.google.com/googleplay/android-developer/answer/14151465).
- [Precios de Cloud Firestore](https://firebase.google.com/docs/firestore/pricing).

## 2. Descripción general

El producto es una app Flutter que valida las palabras en el propio teléfono y solo usa internet para sincronizar las jugadas. Así el costo del servidor se mantiene casi en cero aunque crezca el número de partidas. El reloj de cada turno lo controlan las reglas de Firestore con la hora del servidor, así que nadie puede detenerlo desde su teléfono y no hace falta un servidor propio.

### 2.1 Perspectiva del producto

| Componente | Tecnología | Función |
| --- | --- | --- |
| App móvil | Flutter / Dart | Interfaz, motor de reglas, bot, validación contra el diccionario local |
| Diccionarios | Archivos comprimidos dentro de la app | Listas de palabras en español, en inglés y de nombres propios |
| Identidad | Firebase Authentication (Google; también Apple en iOS) | Identificar al jugador en las partidas en línea. El invitado no tiene cuenta |
| Datos de partida | Cloud Firestore | Un documento por partida: turno, inicio objetivo, fecha límite del turno, palabras usadas |
| Reglas de servidor | Reglas de seguridad de Firestore | Impedir jugadas fuera de turno, fuera de tiempo (con la hora del servidor), con letra incorrecta o repetidas |
| Tareas de servidor | Cloud Functions | Emparejar rivales al azar, arbitrar palabras disputadas, avisar de retos y limpiar partidas abandonadas |
| Notificaciones | Firebase Cloud Messaging | Avisar "te retaron a una partida" |
| Calidad | Crashlytics y Analytics | Registrar errores y medir retención |
| Ingresos | AdMob y Google Play Billing | Anuncios y compra para quitar anuncios |

### 2.2 Usuarios

| Perfil | Descripción | Necesidad principal |
| --- | --- | --- |
| Jugador casual hispanohablante | México y Latinoamérica, 13 años o más | Partidas rápidas contra amigos |
| Hispano bilingüe en EE. UU. | Usa español e inglés a diario | Aprovechar que el juego acepta ambos idiomas |
| Estudiante de idiomas | Aprende español o inglés | Practicar vocabulario (incremento posterior) |
| Administrador | El desarrollador | Ver métricas, moderar apodos, actualizar diccionarios |

### 2.3 Restricciones

- **Presupuesto:** USD 25 únicos (cuenta de Google Play) y MXN 350 al mes de la suscripción de Claude (sección 7.6). El resto del costo recurrente es cercano a cero hasta que haya ingresos.
- **Equipo:** una sola persona, que también diseña, prueba y publica.
- **Plataforma:** Flutter y Dart; todo paquete elegido debe funcionar en Android e iOS.
- **Servidor:** Firebase. Cloud Functions exige el plan Blaze (pago por uso con cuota gratuita), así que se configuran una alerta de presupuesto y un tope de gasto para las funciones desde el primer día (R-10).
- **Publicación:** la cuenta personal nueva de Google Play exige una prueba cerrada con al menos 12 testers durante 14 días seguidos antes de producción.
- **Identificador:** `com.jesuscalva.cadenadepalabras`, el mismo en Android y en iOS. Google Play no permite cambiarlo después de publicar, y Firebase registra la app con él.
- **Público:** general, 13 años o más. El juego no se dirige a niños, para no quedar sujeto a las reglas de anuncios de la categoría familiar.
- **iOS:** requiere la cuenta de Apple (USD 99 al año) y compilar en macOS (Mac propia o un servicio de compilación en la nube).

### 2.4 Supuestos y dependencias

- Existen listas de palabras con licencia que permite uso comercial. Antes de usarlas se verifica la licencia de cada una (secciones 5 y 8).
- El diccionario completo comprimido pesa menos de 8 MB y se carga en memoria en menos de 2 segundos en un teléfono de gama media.
- La capa gratuita de Firestore cubre el tráfico del primer año (unas 600 partidas diarias de 30 jugadas).
- El desarrollador ya domina Flutter; Firebase, AdMob y la publicación en tiendas son nuevos para él.

## 3. Reglas del juego

Gana quien conserve vidas cuando el rival se queda sin ellas. Cada turno corre contra un reloj que se acorta conforme avanza la partida, y ese reloj lo lleva el servidor. Las reglas siguientes son la especificación que deben cumplir al pie de la letra el motor del juego, el bot y las reglas de Firestore.

### 3.1 Especificación

| ID | Regla |
| --- | --- |
| JR-01 | Una partida tiene 2 jugadores: dos personas, o una persona y el bot. El primer turno se asigna al azar. |
| JR-02 | Al iniciar la cadena, ambos teléfonos calculan las mismas 4 letras viables (JR-07) con el algoritmo de JR-18. La semilla es el estado anterior a la transición: `ultimaEscritura` y `seq` tal como estaban antes de escribir. Quien registra la transición los copia en el campo `semilla` (las reglas exigen que coincidan con `resource.data.ultimaEscritura` y `resource.data.seq`), así que la semilla sigue disponible aunque `ultimaEscritura` cambie. También guarda las 4 opciones y `pickDeadline`: la hora del servidor de la transición más 8 s. El jugador que **no** va a responder elige una opción; su elección vale si `request.time < pickDeadline + margen` y si está entre las guardadas. Desde `request.time >= pickDeadline + margen`, cualquiera de los dos registra la elección automática: la primera de las 4. |
| JR-03 | Toda entrada pasa por una sola función de normalización en Dart: las vocales con acento o diéresis, sean precompuestas (á) o letra más marca combinable (a + ´), pasan a su vocal base; n más tilde combinable se convierte en ñ; todo pasa a minúsculas y se quitan los espacios al inicio y al final. La ñ se conserva. El diccionario se prepara con esa misma función. |
| JR-04 | Una palabra es válida si, ya normalizada: (a) tiene al menos 1 letra; las de 1 y 2 letras solo valen si están en una lista revisada a mano (sección 3.3); (b) solo contiene letras de la a a la z y la ñ; (c) empieza con el inicio objetivo (JR-06); (d) está en el diccionario de español, de inglés o de nombres propios; (e) no se ha usado antes en la partida. |
| JR-05 | Una palabra que existe en los dos idiomas (por ejemplo, *animal*) cuenta como una sola. Ya usada en uno, no vale en el otro. |
| JR-06 | El nuevo inicio objetivo son las últimas letras de la palabra normalizada: 1, 2 o 3, según la etapa (JR-09) y las palabras que queden (JR-07). Si la palabra es más corta, se usa entera. Los acentos no cuentan y la ñ es una letra distinta de la n (JR-03). Después de perder una vida se responde con la letra elegida (JR-02), en cualquier etapa. |
| JR-07 | Un inicio de 2 o 3 letras solo se pide si en la lista común (JR-16) quedan al menos 15 palabras sin usar que empiecen con él; si no, se prueba con una letra menos. Una letra es viable si en el diccionario completo queda al menos 1 palabra sin usar que empiece con ella. El conteo usa dos búsquedas binarias en la lista ordenada. Si la última letra no es viable, la letra objetivo se elige entre las viables con la semilla y el algoritmo de JR-18, para que ambos teléfonos obtengan la misma. |
| JR-08 | Una palabra inválida se rechaza con el motivo. Solo cuesta tiempo: el jugador puede reintentar mientras su reloj siga corriendo. |
| JR-09 | La dificultad sube con las palabras aceptadas en la partida, sumando las de los dos jugadores. Palabras 1 a 10: 1 letra y 15 s por turno. Palabras 11 a 20: 2 letras y 15 s. Palabras 21 a 30: 2 letras y 12 s. Desde la 31: hasta 3 letras y 12 s, que bajan 1 s cada 5 palabras (11 s en la 36) hasta un mínimo de 8 s, desde la 51. Perder una vida no regresa a una etapa anterior. |
| JR-10 | El reloj es el del servidor. Al pasar el turno se guarda `deadline`: la hora del servidor más el tiempo del turno. Con un solo margen de 1 s, una jugada vale si `request.time < deadline + margen`, y un tiempo agotado vale si `request.time >= deadline + margen`. Así nunca valen las dos ni ninguna. El mismo corte, con el mismo margen, se aplica a `pickDeadline` (JR-02). La cuenta regresiva en pantalla llega a cero en `deadline`; el margen solo absorbe la latencia. En la partida local contra el bot (RF-14) no hay servidor: el reloj es el del teléfono, también para la semilla de JR-18, y el margen es de 0 s. |
| JR-11 | Si se acaba el tiempo, el jugador pierde una vida y la cadena se reinicia: quien perdió la vida elige entre 4 letras la que le toca al rival (JR-02). |
| JR-12 | Cada jugador empieza con 3 vidas y pierde al llegar a 0. Rendirse equivale a perder. Si alguien se desconecta, su reloj sigue corriendo y pierde vidas por tiempo. Solo la partida contra el bot se pausa (RF-14). |
| JR-13 | **Eliminada el 28 de diciembre de 2026 (versión 0.13).** Daba puntos por las letras de cada palabra. Motivo: decisión de diseño; gana quien conserva sus vidas. |
| JR-14 | La partida no tiene límite de palabras ni puntos: gana quien conserve vidas cuando el rival pierde las suyas o se rinde (JR-12). Si no queda ninguna letra viable (JR-07), gana quien tenga más vidas; si empatan en vidas, es empate. |
| JR-15 | Las fichas de pista se ganan viendo un anuncio antes o entre partidas, con un máximo de 3 guardadas. Usar una durante el turno es instantáneo y no detiene el reloj: muestra una palabra **común** (de la lista del bot) que no se ha usado y empieza con el inicio objetivo. Si a la lista común no le quedan palabras sin usar para ese inicio, la pista no se puede usar y la ficha no se gasta. Se usa como máximo una por turno. |
| JR-16 | El bot no tiene niveles: mejora con las etapas de JR-09. Solo juega palabras de la lista común, que está revisada y dividida en 3 rangos de frecuencia; todas tienen 3 letras o más. Prefiere el rango 1, el más frecuente, en la primera etapa, el 2 en la segunda y el 3 en las dos últimas. Si a ese rango no le quedan palabras sin usar para el inicio objetivo, usa los otros dos, del más frecuente al menos; si tampoco quedan, se le acaba el tiempo y pierde una vida (JR-11). La lista común tiene al menos 60 palabras con cada letra, salvo la ñ: ninguna palabra del diccionario termina en ella, así que el bot solo la recibe si se la eligen. Los inicios de 2 y 3 letras tienen su propio mínimo (JR-07). Hasta la palabra 20 juega una palabra al azar. Desde la 21 prefiere finales difíciles: saca al azar 3 candidatas, o 5 desde la 31, y juega la que le deja al rival el inicio con menos palabras sin usar, después de aplicar JR-07. Al elegir letra (JR-02, JR-11) hace lo mismo: una al azar hasta la palabra 20 y después la que tiene menos palabras. Tarda entre 2 s y el 60 % de su tiempo. El bot puede fallar: a veces deja que se le acabe el tiempo y pierde una vida (JR-11). La probabilidad es de 20, 15, 10 y 5 % por turno, una por etapa, y es configurable (RF-34). La meta es que un jugador promedio le gane cerca del 50 % de las veces. Nunca falla al elegir letra. En la app se llama Leo, por *leer*, y no se usa la palabra "bot". Siempre aparece identificado como jugador automático, con un icono de robot junto a su nombre, que el lector de pantalla también anuncia. |
| JR-17 | Cada escritura en la partida sube en 1 el contador `seq` y guarda la hora del servidor en que ocurrió; las reglas rechazan la escritura que no lo haga. Si una jugada y un tiempo agotado compiten, solo se acepta la primera que llega. |
| JR-18 | Algoritmo determinista, idéntico en Dart y en TypeScript. (1) `t` = `semilla.ultimaEscritura` en milisegundos, truncada hacia abajo. (2) `seed32 = (t mod 2^32) XOR (semilla.seq × 0x9E3779B9 mod 2^32)`. (3) El generador es mulberry32, con cada operación reducida a 32 bits sin signo: en Dart con `& 0xFFFFFFFF`, en TypeScript con `Math.imul` y `>>> 0`. (4) Las letras viables se ordenan siempre igual: a–n, ñ, o–z. (5) Las 4 opciones salen de un Fisher–Yates parcial: en el paso i (de 0 a 3) se intercambia la posición i con la i + (r mod (n − i)), donde r es la siguiente salida del generador y n el número de letras viables. (6) La letra de respaldo de JR-07 es la de posición r mod n con la primera salida. Si hay menos de 4 letras viables se ofrecen todas; si no queda ninguna, la partida termina y se decide por vidas (JR-14). |
| JR-19 | Un reto empieza en `waiting` con `venceEn`: la hora del servidor de creación más 10 min. Al crearlo se avisa al retado (RF-22). Cuando el retado acepta, se guarda `aceptadoEn` y se avisa al retador (RF-22). Cada jugador marca su presencia en `presentes` al abrir la partida. La partida pasa a `picking_letter` si ambos están presentes y `request.time < aceptadoEn + 60 s`. Pasa a `cancelled`, sin penalizar a nadie, si `request.time >= aceptadoEn + 60 s` sin ambos presentes, o si `request.time >= venceEn` sin que nadie acepte. La cancelación la registra cualquiera de los dos jugadores o la función de limpieza. |

### 3.2 Ejemplo

La letra inicial es **l**. El jugador A escribe *Lupita* y el inicio objetivo pasa a **a**. El jugador B escribe *apple* y pasa a **e**. Si A escribe después *español*, vuelve a ser **l**. Si escribe *Lupita* otra vez, se rechaza por JR-04 (e).

Desde la palabra 11 se piden 2 letras: después de *casa*, el rival empieza con **sa** (*sapo*). Desde la 31 se piden hasta 3: después de *pescado*, con **ado** (*adobe*). Si con esas 3 quedan menos de 15 palabras comunes sin usar, se piden 2, y si tampoco llegan, 1 (JR-07).

### 3.3 Decisiones abiertas

Cada fila tiene un valor propuesto, que es el que se usa en este documento. Cambiarlo antes del incremento 1 no altera la estimación.

| Decisión | Propuesta | Alternativa |
| --- | --- | --- |
| Longitud mínima | 1 letra. De las palabras de 1 y 2 letras, solo valen las 112 revisadas por el desarrollador (*yo*, *no*, *it*), porque las fuentes traen abreviaturas e iniciales. El bot y las pistas usan solo las de 3 o más (decidido el 28 de diciembre de 2026) | 3 letras |
| Plurales y verbos conjugados | Se aceptan | Solo la forma de diccionario (singular, infinitivo) |
| Verbos con pronombres pegados (*dámelo*, *hacerlo*) | No se aceptan si no están en las fuentes. El infinitivo con -se es la excepción, porque es la entrada del diccionario: valen las dos formas, *acurrucar* y *acurrucarse*. Se acepta si el verbo está en el diccionario y Wikidata lo registra con -se, o si esa forma tiene 1,000 usos o más en Google Books (decidido el 27 de diciembre de 2026) | Se aceptan todos |
| Nombres propios | Nombres de pila. En inglés, también días de la semana, meses, idiomas y nacionalidades (*monday*, *english*), que se escriben en minúscula como las demás palabras (decidido el 27 de diciembre de 2026) | También países y ciudades |
| Tiempo por turno | 15 s; 12 s desde la palabra 21, y desde la 31 baja 1 s cada 5 palabras hasta 8 s (JR-09, decidido el 28 de diciembre de 2026) | 20 s, baja 1 s cada 5 palabras, mínimo 8 s |
| Letras que se piden | 1; 2 desde la palabra 11 y hasta 3 desde la 31 (JR-09, decidido el 28 de diciembre de 2026) | Siempre 1 |
| Margen de latencia | 1 s; 0 s en la partida local contra el bot (decidido el 27 de diciembre de 2026) | 1.5 s |
| Vidas | 3 | 2 |
| Quién elige la letra tras perder una vida | Quien perdió la vida | Quien la ganó (más presión) |
| Elección automática al vencer `pickDeadline` | La primera de las 4 opciones | Otra de las 4, con la misma semilla |
| Umbral de letra viable | 1 palabra sin usar (decidido el 28 de diciembre de 2026) | 5 palabras sin usar |
| Mínimo para pedir 2 o 3 letras | 15 palabras sin usar de la lista común (decidido el 28 de diciembre de 2026). El diccionario completo tiene muchas muy raras: con *ia* hay 24, pero ninguna común, y 1,149 palabras comunes terminan así | 15 palabras del diccionario completo. En la simulación, quien busca a propósito esos finales le gana al bot el 96 % de las veces |
| Límite de palabras | Sin límite. Contra el bot, la partida mediana de un jugador promedio simulado dura 24 palabras y 3.6 minutos; la más larga, 13 minutos con uno experto. Gana el 36 % un jugador simulado novato, el 50 % uno promedio y el 66 % uno experto (decidido el 28 de diciembre de 2026) | 60 |
| Mínimo de palabras comunes por letra | 60, salvo la ñ. Con 2 o 3 letras vale el mínimo de 15 de JR-07. En la simulación, el bot nunca se queda sin palabras, y un jugador que conoce todo el diccionario y le deja siempre los finales con menos palabras comunes gana el 54 % de las veces (cifras del 28 de diciembre de 2026) | Más palabras, revisadas a mano |
| Groserías, vocabulario sexual (*orgasmo*, *prostituta*) y temas delicados (*violación*, *suicidio*, *nazi*) | Se aceptan si están en el diccionario. El bot y las pistas no las usan: las listas de exclusión las quitan de la lista común (decidido el 27 de diciembre de 2026) | Se filtran con una lista negra |
| Palabras que podrían molestarle a un niño (*muerte*, *matar*, *guerra*, *cerveza*) | Se aceptan. El bot y las pistas no las usan, igual que los temas delicados (decidido el 28 de diciembre de 2026) | El bot las usa |
| Palabras raras que en el bot parecen un error (*ños*, *ñor*, *ñas*) | Se aceptan. El bot y las pistas no las usan, igual que las groserías (decidido el 28 de diciembre de 2026) | El bot las usa |
| Insultos de odio (racistas, homófobos, etc.) | Se quitan del diccionario completo con una lista de exclusión, así que nadie puede jugarlos (decidido el 27 de diciembre de 2026) | Se aceptan como las demás groserías |
| Modo asíncrono (24 h por turno) | Después del lanzamiento, si los jugadores lo piden | Desde el lanzamiento, junto al modo en vivo |

### 3.4 Máquina de estados de la partida

Una partida en vivo pasa por cinco estados, y las reglas de Firestore solo aceptan las transiciones del diagrama (RF-36). Como cada transición exige subir `seq` en 1 (JR-17), dos escrituras que compiten no pueden aceptarse las dos.

```mermaid
stateDiagram-v2
    [*] --> waiting: reto creado (venceEn = +10 min)
    waiting --> picking_letter: ambos presentes antes de aceptadoEn + 60 s (JR-19)
    waiting --> cancelled: reto vencido, o nadie presente a los 60 s (JR-19)
    picking_letter --> playing: letra elegida, o pickDeadline + margen vencido (JR-02)
    picking_letter --> finished: rendición (RF-10)
    playing --> playing: palabra válida, nuevo inicio y deadline (JR-06, JR-10)
    playing --> picking_letter: tiempo agotado, −1 vida, quedan vidas (JR-11)
    playing --> finished: 0 vidas, rendición o sin letras viables
    finished --> [*]
    cancelled --> [*]
```

Cada transición sube `seq` en 1 (JR-17), así que dos escrituras que compiten nunca se aceptan las dos.

La vuelta de `playing` a `picking_letter` ocurre solo si al jugador le quedan vidas; si llega a 0, la partida pasa a `finished`. El documento de la partida guarda estos campos:

| Campo | Contenido |
| --- | --- |
| `estado` | `waiting`, `picking_letter`, `playing`, `finished` o `cancelled` |
| `seq` | Contador de escrituras; cada una lo sube en 1 (JR-17) |
| `ultimaEscritura` | Hora del servidor de la última escritura. Las reglas exigen que sea igual a `request.time` |
| `semilla` | Copia de `ultimaEscritura` y `seq` tal como estaban antes de la transición que calculó las opciones o la letra de respaldo. Las reglas exigen que coincida con `resource.data`; es la entrada de JR-18 y permite que el rival o el arbitraje la recalculen después |
| `turnoDe`, `inicioObjetivo` | Quién debe responder y con qué letras: de 1 a 3 (JR-06) |
| `deadline` | Fecha límite del turno, en hora del servidor (JR-10) |
| `opciones`, `pickDeadline` | Las 4 letras calculadas y el límite de 8 s para elegir (JR-02) |
| `venceEn`, `aceptadoEn`, `presentes` | Vencimiento del reto, momento de la aceptación y presencia de cada jugador (JR-19) |
| `vidas`, `palabras` | Vidas de cada jugador y palabras usadas |
| `versionDiccionario` | Versión con la que se creó la partida (RF-26) |

## 4. Requerimientos funcionales

Son 40 requerimientos vigentes: 29 Must, 9 Should y 2 Could. RF-12 y RF-07 se eliminaron en las versiones 0.9 y 0.16, y sus ID no se reutilizan. Los Must son el mínimo para publicar en Android, salvo RF-40, que solo aplica a iOS. Dos de ellos son Must por razones de negocio: la pista por anuncio (RF-20), que es la principal fuente de ingresos, y el bot (RF-14), que garantiza que siempre haya rival. La columna "Inc." indica el incremento de la sección 6 en que se entrega cada requerimiento (I0 a I5).

### 4.1 Cuenta y perfil

| ID | Requerimiento | Prioridad | Inc. |
| --- | --- | --- | --- |
| RF-01 | El jugador puede jugar contra el bot como invitado: sin cuenta, sin dar ningún dato y sin internet. Para jugar contra otra persona, sea un amigo o un rival al azar, debe iniciar sesión (RF-03, RF-40). La app se lo pide al tocar una de esas opciones, no al abrirse. | Must | I1 |
| RF-02 | Al iniciar sesión por primera vez, y después de aceptar los términos de uso (RF-42), el jugador elige un apodo único y un avatar de una lista fija. El apodo tiene de 3 a 16 caracteres: letras de la a a la z, ñ, números y guion bajo, sin acentos. Las mayúsculas no lo hacen distinto: *Lupita22* y *lupita22* son el mismo. La app lo revisa con el filtro completo de groserías, y las reglas de Firestore rechazan además las más graves, por si alguien usa una app modificada. Ni el apodo ni el avatar se pueden cambiar, así que la app pide confirmarlos antes de guardarlos. En casos justificados, el jugador puede pedir por correo que se corrija su apodo, y lo hace el administrador desde la consola de Firebase. | Must | I1 |
| RF-03 | El jugador inicia sesión con Google, y puede cerrarla. Al hacerlo en otro teléfono recupera su apodo y sus datos. Con la sesión iniciada también puede jugar contra el bot. | Must | I1 |
| RF-04 | El jugador puede borrar su cuenta y todos sus datos desde la app, y pedirlo desde una página web, como exige Google Play. Su apodo queda libre. Solo se conservan los reportes, hasta que vencen (RF-41). | Must | I1 |
| RF-40 | En iOS, el jugador también puede iniciar sesión con Apple. Apple exige una opción así a las apps que ofrecen Google. | Must | I5 |
| RF-41 | El jugador puede reportar a otro jugador y bloquearlo. Quien está bloqueado no puede retarlo (RF-06) ni ser su rival al azar (RF-13). Los bloqueos y los reportes se guardan con el identificador interno de cada cuenta, nunca solo con el apodo. Los reportes le llegan al administrador (RF-35) y se conservan 90 días desde que se envían, también si la cuenta ya no existe; el administrador borra los vencidos una vez por semana con `tools/borrar_reportes_vencidos.mjs`. | Must | I1 |
| RF-42 | La edad mínima para crear una cuenta es de 13 años. Antes de elegir apodo, la app pide la fecha de nacimiento, sin decir qué edad hace falta y sin guardarla; si el jugador no la cumple, borra la cuenta recién creada, le ofrece jugar contra el bot y, durante 24 horas, no permite iniciar sesión en ese teléfono. Para eso el teléfono guarda solo la hora del intento. Después, el jugador acepta los términos de uso y la política de privacidad, publicados en una página web. De cada versión aceptada se guardan el número y la hora del servidor; si cambian, se piden de nuevo. | Must | I1 |
| RF-05 | El jugador ve sus estadísticas: partidas jugadas y ganadas, palabra más larga, racha. | Could | I4 |

### 4.2 Partidas

| ID | Requerimiento | Prioridad | Inc. |
| --- | --- | --- | --- |
| RF-06 | El jugador busca a un amigo por su apodo y le crea un reto en vivo. El reto se guarda con el identificador interno de cada cuenta. Los dos necesitan una cuenta (RF-03). El reto vence a los 10 minutos si nadie lo acepta. | Must | I1 |
| RF-07 | **Eliminado el 31 de diciembre de 2026 (versión 0.16).** Era el enlace para invitar a un amigo por WhatsApp u otra app. Motivo: decisión de diseño; el crecimiento debe ser orgánico, y quien quiera jugar descarga la app. | — | — |
| RF-08 | La pantalla de inicio ofrece tres opciones: jugar contra el bot, retar a un amigo y jugar contra un rival al azar (RF-13). Las dos últimas piden iniciar sesión (RF-01). | Must | I1 |
| RF-09 | Un jugador solo puede estar en una partida en vivo a la vez. | Should | I1 |
| RF-10 | El jugador puede rendirse en cualquier momento de la partida (JR-12). | Must | I1 |
| RF-11 | Al terminar, cualquiera de los dos puede proponer la revancha con el mismo rival. | Should | I2 |
| RF-12 | **Eliminado el 28 de diciembre de 2026 (versión 0.9).** Era la partida entre dos personas en un mismo teléfono, con una transición de 3 s para pasárselo. Motivo: decisión de diseño; el juego no tendrá pantallas de "Pasa el teléfono a…". | — | — |
| RF-13 | "Rival al azar" busca a otro jugador con cuenta; si no aparece en 15 s, ofrece jugar contra el bot. | Should | I2 |
| RF-14 | El jugador puede jugar contra el bot (JR-16) también sin internet, con o sin cuenta (RF-01). No se elige dificultad: la partida empieza al tocar el botón y se vuelve más difícil sola (JR-09). Si la app pasa a segundo plano o se apaga la pantalla, la partida contra el bot se pausa: al volver se muestra el botón "Continuar" y, al tocarlo, el reloj sigue desde donde estaba. Las partidas en línea no se pausan (JR-12). | Must | I0 |

### 4.3 Turno y validación

| ID | Requerimiento | Prioridad | Inc. |
| --- | --- | --- | --- |
| RF-15 | La pantalla de partida muestra el inicio objetivo, las palabras usadas, las vidas y la cuenta regresiva del turno, y la elección entre 4 letras cuando se reinicia la cadena (JR-02). En la palabra anterior resalta las letras que hay que usar. Al subir de etapa (JR-09) muestra un aviso de 3 s, como "¡Ahora con 2 letras!". | Must | I0 |
| RF-16 | La app valida la palabra en el teléfono según JR-03 a JR-07 y responde en menos de 100 ms con el motivo si la rechaza. | Must | I0 |
| RF-17 | Una jugada válida se guarda en el servidor. Las reglas de Firestore rechazan las que llegan fuera de turno, con otro inicio, repetidas, después de `deadline` más el margen (JR-10) o sin subir `seq` (JR-17). | Must | I1 |
| RF-18 | La app del rival vuelve a validar cada palabra recibida. Si no la encuentra, pide arbitraje a una Cloud Function. Mientras se arbitra, la partida sigue; si la palabra no existe, la jugada se anula y quien la envió pierde al terminar. La función usa la misma versión de diccionario que la partida y la misma estructura compacta (RNF-19). | Should | I2 |
| RF-19 | Cuando la cuenta regresiva del jugador en turno llega a cero, la app del rival registra el tiempo agotado. Las reglas solo lo aceptan si `request.time >= deadline + margen` (JR-10, JR-11). | Must | I1 |
| RF-20 | El jugador gana fichas de pista viendo anuncios fuera de la partida y las usa durante el turno sin detener el reloj (JR-15). | Must | I2 |
| RF-21 | El jugador puede reportar una palabra rechazada que sí existe, o una aceptada que no debería. Los reportes alimentan las actualizaciones del diccionario. | Should | I1 |
| RF-36 | La partida sigue la máquina de estados de la sección 3.4. Las reglas de Firestore solo aceptan esas transiciones, cada una con `seq` + 1 y `ultimaEscritura` igual a `request.time`. | Must | I1 |
| RF-37 | La app calcula su diferencia con la hora del servidor (comparando `ultimaEscritura` de cada escritura confirmada con su hora local) y la usa para la cuenta regresiva, aunque el reloj del teléfono esté desfasado. | Must | I1 |
| RF-39 | El cliente que no hizo una escritura recalcula, con el campo semilla y el algoritmo de JR-18, las opciones de letra, el inicio objetivo y la letra de respaldo (JR-02, JR-07). Si no coinciden con las guardadas, pide arbitraje (RF-18). Para el inicio objetivo, la función también necesita la lista común (JR-07). | Should | I2 |

### 4.4 Notificaciones

| ID | Requerimiento | Prioridad | Inc. |
| --- | --- | --- | --- |
| RF-22 | Al crearse un reto (RF-06) o una revancha (RF-11), al rival le llega la notificación "X te retó". Cuando la acepta, al retador le llega "X aceptó tu reto", con 60 s para entrar (JR-19). Las dos van en el idioma del teléfono de quien las recibe. | Must | I1 |
| RF-23 | Si en los 60 s posteriores a la aceptación no están presentes los dos jugadores, la partida pasa a `cancelled` sin penalizar a nadie (JR-19). | Must | I1 |
| RF-24 | El jugador activa o desactiva las notificaciones en ajustes; la app pide el permiso del sistema la primera vez que se necesita. | Must | I1 |

### 4.5 Diccionarios

| ID | Requerimiento | Prioridad | Inc. |
| --- | --- | --- | --- |
| RF-25 | Al iniciar, la app carga los diccionarios incluidos en segundo plano, sin bloquear la interfaz. | Must | I0 |
| RF-26 | Cada partida guarda la versión de diccionario con la que se creó, para que ambos jugadores validen igual. | Must | I1 |
| RF-27 | La app descarga una versión nueva del diccionario cuando el servidor la publica y la usa en las partidas nuevas. | Could | I4 |
| RF-38 | Una herramienta en Dart, que usa la función de normalización del motor (JR-03), genera desde un solo proceso dos archivos: el diccionario completo compacto, para validar y contar letras viables, y la lista de palabras comunes en 3 rangos de frecuencia, para el bot (JR-16), las pistas y decidir cuándo se piden 2 o 3 letras (JR-07). La herramienta comprueba que la segunda sea un subconjunto exacto de la primera y que tenga al menos 60 palabras con cada letra, salvo la ñ (JR-16). | Must | I0 |

### 4.6 Idioma de la interfaz

| ID | Requerimiento | Prioridad | Inc. |
| --- | --- | --- | --- |
| RF-28 | La interfaz se muestra en español si el idioma del sistema empieza con "es" y en inglés en cualquier otro caso. | Must | I0 |
| RF-29 | El jugador puede elegir el idioma de la interfaz en ajustes, independientemente del sistema. | Should | I2 |
| RF-30 | El idioma de la interfaz no limita las palabras: siempre se aceptan español e inglés. | Must | I0 |

### 4.7 Monetización y administración

| ID | Requerimiento | Prioridad | Inc. |
| --- | --- | --- | --- |
| RF-31 | Antes de pedir anuncios, la app muestra el formulario de consentimiento de Google (UMP) en los países que lo exigen. | Must | I2 |
| RF-32 | Al terminar una partida se muestra un anuncio intersticial, como máximo uno cada 3 partidas y nunca durante un turno. | Must | I2 |
| RF-33 | Una compra única "Quitar anuncios" elimina los intersticiales, conserva las pistas voluntarias y se restaura al reinstalar. | Must | I2 |
| RF-34 | El administrador cambia sin publicar una versión nueva: umbral de letra viable, mínimo de palabras para pedir 2 o 3 letras, frecuencia de anuncios, etapas y tiempos por turno (JR-09), y dificultad del bot, incluidas sus tasas de fallo (JR-16) (Remote Config). En el código, los valores de la partida y del bot están en un solo archivo: `packages/motor/lib/src/configuracion.dart`. | Should | I2 |
| RF-35 | El administrador bloquea un apodo ofensivo o una cuenta tramposa desde la consola de Firebase. | Should | I2 |

## 5. Requerimientos no funcionales

Los tres que más condicionan el diseño son el costo (RNF-07), la memoria del diccionario (RNF-03) y el idioma (RNF-15). Por la memoria, el diccionario no se guarda como un `Set<String>` de Dart: con alrededor de un millón de palabras ocuparía decenas de megabytes. Se guarda como una lista ordenada en un solo bloque de bytes, con búsqueda binaria, o como un DAWG.

| ID | Categoría | Requerimiento | Verificación |
| --- | --- | --- | --- |
| RNF-01 | Rendimiento | La app abre en menos de 3 s en un teléfono de gama media (4 GB de RAM). | Medición en dispositivo real en cada incremento |
| RNF-02 | Rendimiento | El diccionario termina de cargar en menos de 2 s, en segundo plano. | Prueba de rendimiento automatizada |
| RNF-03 | Rendimiento | El diccionario ocupa 40 MB de memoria o menos. | Perfilador de memoria de Flutter DevTools |
| RNF-04 | Rendimiento | Una jugada aparece en el teléfono del rival en menos de 1 s (percentil 95) cuando ambos tienen conexión. La cuenta regresiva de ambos teléfonos difiere en menos de 1 s, aunque sus relojes estén desfasados (RF-37). | Prueba con dos dispositivos, uno con la hora adelantada 2 minutos |
| RNF-05 | Confiabilidad | Si se pierde la conexión durante la partida, la app lo indica y reintenta; una jugada reenviada se guarda una sola vez. El reloj del servidor sigue corriendo. | Prueba en modo avión |
| RNF-06 | Confiabilidad | Al menos 99.5 % de las sesiones terminan sin cierre inesperado. | Crashlytics |
| RNF-07 | Costo | Cada jugada genera como máximo 1 escritura y 2 lecturas de documento en Firestore. El gasto en Firebase no pasa de USD 5 al mes hasta 1,000 jugadores diarios. | Panel de uso de Firebase y alerta de presupuesto en USD 10 |
| RNF-08 | Tamaño | La descarga desde Google Play pesa 30 MB o menos. | Informe de tamaño de Play Console |
| RNF-09 | Seguridad | Cada regla de Firestore tiene pruebas automatizadas, incluidas las que deben rechazar. Hay pruebas específicas para el límite exacto `deadline + margen` y para dos escrituras que compiten por el mismo `seq`. | Emulador de Firebase en la integración continua |
| RNF-10 | Seguridad | App Check (Play Integrity) está activo, y el código de la app no contiene claves privadas. | Revisión de código y consola de Firebase |
| RNF-11 | Privacidad | La app no recopila la ubicación precisa. Al iniciar sesión, Google o Apple entregan el nombre, el correo y, en Google, la foto: solo los guarda Firebase Authentication para identificar la cuenta, no se copian a Firestore y ningún otro jugador los ve; lo público es el apodo y el avatar (RF-02). La fecha de nacimiento no sale del teléfono (RF-42). La política de privacidad está publicada y coincide con la sección "Seguridad de los datos" de Google Play. | Lista de verificación antes de cada publicación |
| RNF-12 | Legalidad | Cada lista de palabras y de frecuencias tiene una licencia que permite uso comercial, registrada en el repositorio. | Archivo de licencias revisado en I0 |
| RNF-13 | Usabilidad | Un jugador nuevo que conoce el apodo de su amigo le envía su primer reto en 60 s o menos desde que abre la app, con el inicio de sesión incluido. | Prueba con 5 personas que no conocen el juego |
| RNF-14 | Accesibilidad | Los botones miden al menos 48 dp, el texto cumple contraste WCAG AA, se respeta el tamaño de letra del sistema y los controles tienen etiqueta para TalkBack. | Accessibility Scanner de Google |
| RNF-15 | Idioma | Todos los textos visibles están en archivos ARB (español e inglés), sin cadenas escritas en el código. Fechas y números usan el formato local. La ficha de la tienda existe en es-419, es-US y en-US. | Regla de análisis estático y revisión de la ficha |
| RNF-16 | Portabilidad | La app funciona en Android 8.0 o superior y apunta al nivel de API que Google Play exija en la fecha de publicación. | Configuración de compilación |
| RNF-17 | Portabilidad | Ningún paquete ni código es exclusivo de Android. Una vez por incremento se compila para iOS sin firmar, en un equipo macOS en la nube. | Tarea de GitHub Actions |
| RNF-18 | Mantenibilidad | El motor del juego es Dart puro, sin dependencias de Flutter ni de Firebase, con cobertura de pruebas de 80 % o más. El código pasa `flutter analyze` sin advertencias. | Integración continua |
| RNF-19 | Consistencia | La búsqueda en el diccionario, la obtención de la semilla y el algoritmo de JR-18 dan exactamente el mismo resultado en Dart (app) y en TypeScript (Cloud Function). Un mismo archivo de casos de prueba (palabras, semillas con su seq, y las opciones y letras de respaldo esperadas) se ejecuta en ambas. | Integración continua |
| RNF-20 | Consistencia | La función de normalización (JR-03) pasa una tabla exhaustiva de casos: formas precompuestas y combinables de á, é, í, ó, ú, ü y ñ, mayúsculas y caracteres que deben rechazarse. Esa misma tabla se aplica a la herramienta de preparación. | Pruebas unitarias en I0 |

## 6. Ciclo de vida

El modelo es **incremental e iterativo, guiado por riesgos**: seis incrementos (I0 a I5) hechos en iteraciones de 2 semanas. Cada incremento cierra con un hito de criterios verificables, y los incrementos que atacan los riesgos más grandes van primero.

### 6.1 Por qué este modelo

| Modelo | Ventaja | Por qué no basta solo |
| --- | --- | --- |
| Cascada | Fases claras y fáciles de documentar | Las reglas y la monetización se validan con jugadores reales, y en cascada eso llega hasta el final |
| Espiral | Pone el riesgo en el centro | Su carga de gestión es pesada para una sola persona |
| Scrum | Iteraciones cortas y entregas frecuentes | Supone un equipo con roles separados (Product Owner, Scrum Master) |
| **Incremental guiado por riesgos** | Toma el análisis de riesgo de la espiral y las iteraciones de Scrum, a la medida de un solo desarrollador | Elegido |

### 6.2 Incrementos e hitos

*Diagram: Cuatro incrementos llevan al lanzamiento en Android; iOS lo paga el juego (ciclo de vida · 6 incrementos, 4 hitos)*

Cada hito (rombo) debe cumplirse antes de empezar el incremento siguiente\
I0 · Fundamentos · Diccionarios, motor de reglas, partida contra el bot\
H0: partida contra el bot en un teléfono real; diccionario ≤ 40 MB; COCOMO recalibrado\
I1 · Multijugador en vivo · Cuentas, retos en vivo, reloj del servidor, avisos\
H1: partida en vivo entre 2 teléfonos; reglas de tiempo probadas\
I2 · Monetización y pulido · Anuncios, fichas de pista, rival al azar, arbitraje\
H2: versión candidata con anuncios, compra y política de privacidad\
I3 · Prueba cerrada y lanzamiento · 14 días con 12+ testers, ficha es/en, producción\
H3: app en producción en México, Latinoamérica y EE. UU.\
I4 · Crecimiento · Estadísticas, modo asíncrono\
I5 · iOS · Empieza cuando los ingresos cubran USD 99

Dos condiciones de orden, por las políticas de Google Play: ninguna versión con inicio de sesión se publica ahí, ni en una prueba, antes de poder borrar la cuenta (RF-04); y el juego en línea no se abre a los jugadores sin términos aceptados, reportes y bloqueos (RF-41, RF-42). Antes de abrirlo también se actualiza la política de privacidad con los datos de las partidas, los retos y las notificaciones, se sube su versión y los jugadores la aceptan de nuevo.

I0 va primero porque ahí se prueban los riesgos técnicos mayores: licencias de los diccionarios, memoria y tamaño (R-03, R-04, R-05). También se construye ahí el bot, que solo necesita el motor local y asegura rival desde el primer día (R-01). I3 no puede comprimirse: los 14 días de prueba cerrada son obligatorios.

| Incremento | Requerimientos | Criterio de salida verificable |
| --- | --- | --- |
| I0 Fundamentos | RF-14, 15, 16, 25, 28, 30, 38; RNF-02, 03, 12, 15, 18, 20 | Partida contra el bot completa en un teléfono real; diccionario medido; licencias registradas; COCOMO recalibrado con horas reales |
| I1 Multijugador en vivo | RF-01 a 04, 06, 08 a 10, 17, 19, 21 a 24, 26, 36, 37, 41, 42; RNF-04, 05, 07, 09 | Dos teléfonos, cada uno con su cuenta, juegan una partida en vivo completa desde un reto por apodo; el invitado solo puede jugar contra el bot; las reglas de tiempo y de turno rechazan jugadas tardías en pruebas; el aviso de reto llega |
| I2 Monetización y pulido | RF-11, 13, 18, 20, 29, 31 a 35, 39; RNF-06, 10, 11, 13, 14, 19 | Anuncios de prueba, fichas de pista, compra en el entorno de pruebas y consentimiento funcionando; rival al azar con respaldo del bot; política de privacidad publicada |
| I3 Prueba cerrada y lanzamiento | RNF-01, 08, 16; ficha de la tienda | 14 días seguidos con 12 testers o más (meta: 15 a 20); acceso a producción aprobado; publicada en México, Latinoamérica y EE. UU. |
| I4 Crecimiento | RF-05, 27; modo asíncrono | Se define con las métricas de retención al día 1 y al día 7 |
| I5 iOS | RF-40; RNF-17 | Publicada en App Store; empieza cuando los ingresos acumulados cubran USD 99 |

### 6.3 Prácticas en cada iteración

1. **Planeación (30 min):** elegir tarjetas del tablero de GitHub Projects. Cada tarjeta cita su ID (RF o RNF), lo que mantiene la trazabilidad.
2. **Desarrollo:** Git en GitHub, rama principal siempre publicable, ramas cortas por tarea, mensajes con Conventional Commits y versiones con versionado semántico.
3. **Integración continua (GitHub Actions):** `flutter analyze`, pruebas unitarias y de widgets, y pruebas de reglas en el emulador de Firebase en cada cambio. Una vez por incremento, compilación para iOS sin firmar.
4. **Revisión:** demostración en un teléfono real contra los criterios de aceptación.
5. **Retrospectiva (15 min):** qué funcionó, qué cambiar y revisión del registro de riesgos (sección 8).

Una tarea está **terminada** cuando cumple su criterio, sus pruebas pasan, sus textos existen en español e inglés, no deja advertencias del analizador, se probó en un teléfono real y sus horas quedaron anotadas.

**Control de cambios:** un requerimiento nuevo entra como fila en la sección 4 con prioridad e incremento. Un Must nuevo obliga a sacar otro de tamaño parecido o a reestimar la sección 7.

## 7. Estimación de costos con COCOMO II

Con los datos reales de I0, la estimación para llegar al lanzamiento en Android es de **unas 36 horas del desarrollador**, 9 de ellas ya trabajadas (sección 7.7). La estimación original con COCOMO II era de 28.8 personas-mes (unas 4,380 horas). La diferencia se debe a que el código lo escribe un asistente de IA: las horas reales son de revisión y decisión. Las secciones 7.2 a 7.5 conservan la estimación original. El gasto en efectivo antes del lanzamiento es de USD 25 más MXN 350 al mes de la suscripción de Claude (sección 7.6).

### 7.1 Método

Se usa COCOMO II.2000 en su modelo Post-Arquitectura, con las constantes publicadas (A = 2.94, B = 0.91, C = 3.67, D = 0.28). El alcance estimado son los incrementos I0 a I3, es decir, todos los Must y Should; I4 e I5 se estimarán cuando se planeen.

```latex
PM = A \cdot \mathrm{KSLOC}^{E} \cdot \prod_{i=1}^{17} EM_i \qquad E = B + 0.01 \sum_{j=1}^{5} SF_j
```

```latex
TDEV = C \cdot PM^{F} \qquad F = D + 0.2\,(E - B)
```

### 7.2 Tamaño

El tamaño se estimó por módulo con tres valores (optimista, más probable y pesimista) combinados con PERT: (O + 4M + P) / 6. Se cuentan líneas de Dart, TypeScript y reglas de Firestore escritas a mano; no se cuentan el código generado, las pruebas ni los textos traducidos.

*Chart: Tamaño estimado por módulo en líneas de código (estimación propia por módulo · 14 módulos, incrementos I0 a I3, modo en vivo)*

Líneas de código por módulo: punto = estimación PERT; línea = de optimista a pesimista\
líneas de código fuente (SLOC)

El total es de **10.08 KSLOC**, con un rango de 6.75 a 14.9 KSLOC. La interfaz es casi un tercio del tamaño: es donde más rinde reutilizar componentes. Frente al diseño asíncrono, el modo en vivo agrega el bot y el emparejamiento, y quita los recordatorios y la lista de partidas pendientes. Los ajustes de las versiones 0.3 y 0.4 (semilla guardada, generador compartido, ventana de presencia, contador \`seq\`, máquina de estados, corrección del reloj del teléfono, normalización propia y doble archivo de diccionario) precisan el diseño de módulos ya estimados y caben en sus valores más probables, así que no cambian el tamaño.

### 7.3 Factores de escala

| Factor | Valoración | Valor | Justificación |
| --- | --- | --- | --- |
| PREC, precedentes | Nominal | 3.72 | Domina Flutter, pero es su primer juego multijugador con Firebase |
| FLEX, flexibilidad | Alta | 2.03 | Los requerimientos los fija el propio desarrollador; las políticas de las tiendas sí son rígidas |
| RESL, arquitectura y riesgos | Nominal | 4.24 | Hay plan de riesgos, pero el diccionario compacto y el arbitraje aún no se prueban |
| TEAM, cohesión del equipo | Muy alta | 1.10 | Una sola persona, sin problemas de comunicación |
| PMAT, madurez del proceso | Baja | 6.24 | Proceso nuevo, sin historial de proyectos anteriores |

La suma es 17.33, así que E = 0.91 + 0.1733 = **1.0833**.

### 7.4 Multiplicadores de esfuerzo

| Multiplicador | Valoración | Valor | Justificación |
| --- | --- | --- | --- |
| RELY, confiabilidad requerida | Baja | 0.92 | Un fallo molesta, pero sus pérdidas se recuperan fácilmente |
| DATA, tamaño de los datos | Alta | 1.14 | Los diccionarios (unos 15 MB de texto) son grandes frente al código y hay que probarlos |
| PCON, continuidad del personal | Alta | 0.90 | La misma persona de principio a fin |
| APEX, experiencia en este tipo de app | Baja | 1.10 | Primer juego multijugador |
| LTEX, experiencia en lenguaje y herramientas | Alta | 0.91 | Ya programa en Flutter y Dart |
| TOOL, herramientas | Alta | 0.90 | IDE moderno, integración continua y emulador de Firebase |
| SITE, desarrollo en varios sitios | Extra alta | 0.80 | Una persona en un solo lugar |

Los otros 10 multiplicadores son Nominal (1.00): CPLX, RUSE, DOCU, TIME, STOR, PVOL, ACAP, PCAP, PLEX y SCED. El producto de los 17 es **0.680**.

### 7.5 Esfuerzo y duración

PM = 2.94 × 10.075^1.0833 × 0.680 = **24.4 personas-mes** para elaboración y construcción. Con el tamaño optimista y el pesimista, el resultado va de 15.8 a 37.3 personas-mes. La duración nominal sería de 10.0 meses, pero supone un equipo promedio de 2.4 personas. La complejidad (CPLX) se mantiene en Nominal porque el reloj lo resuelven las reglas de Firestore, sin un servidor en tiempo real propio.

Como verificación cruzada, COCOMO básico en modo orgánico (2.4 × KSLOC^1.05) da 27.1 personas-mes, un 11 % más. Los dos modelos coinciden en el orden de magnitud.

COCOMO II (distribución MBASE/RUP) suma un 6 % para la fase de inicio y un 12 % para la de transición. El 100 % de elaboración y construcción se reparte entre I0, I1 e I2 según su tamaño (30 %, 44 % y 25 %, redondeados). Una persona-mes equivale a 152 horas.

| Fase COCOMO | Incremento | Personas-mes | Horas |
| --- | --- | --- | --- |
| Inicio (6 %) | I0: este documento y preparación | 1.47 | 223 |
| Elaboración y construcción | I0 Fundamentos | 7.45 | 1,132 |
| Elaboración y construcción | I1 Multijugador en vivo | 10.86 | 1,650 |
| Elaboración y construcción | I2 Monetización y pulido | 6.12 | 931 |
| Transición (12 %) | I3 Prueba cerrada y lanzamiento | 2.93 | 446 |
| **Total** (con redondeo) |  | **28.82** | **4,381** |

Con un solo desarrollador, la duración depende de las horas por semana que le dedique:

| Dedicación | Meses hasta el lanzamiento |
| --- | --- |
| 40 horas por semana | 25.3 |
| 30 horas por semana | 33.7 |
| 20 horas por semana | 50.6 |

### 7.6 Costo

- **Valor del trabajo:** con la estimación recalibrada, 0.236 personas-mes = **MXN 6,203**. Con la original, 28.82 personas-mes × MXN 26,326 al mes ([salario promedio de un desarrollador Flutter en México según Jooble](https://mx.jooble.org/salary/desarrollador-flutter)) = **MXN 758,807**. No es un gasto en efectivo: es lo que costaría contratar ese trabajo, o lo que dejas de ganar haciéndolo tú.
- **Gasto mensual:** **MXN 350** de la suscripción de Claude, el asistente que escribe el código (dato del desarrollador, 28 de diciembre de 2026). Corre cada mes que dure el desarrollo.
- **Gasto único hasta el lanzamiento:** USD 25 de la cuenta de Google Play (si aún no se ha pagado). Firebase, GitHub Actions y Firebase Hosting (con su dominio gratuito `.web.app`, que sirve para la política de privacidad y la página para borrar la cuenta) cuestan USD 0 dentro de sus capas gratuitas.
- **Después del lanzamiento:** USD 99 al año de Apple, solo al empezar I5, y Firebase por encima de la capa gratuita, vigilado con una alerta en USD 10 al mes.

### 7.7 Recalibración al cerrar I0

COCOMO II se calibró con proyectos de empresas. Su resultado incluye diseño, pruebas, documentación, integración y retrabajo, tareas que las estimaciones informales suelen olvidar. Para un solo desarrollador con Flutter y Firebase puede desviarse en cualquier dirección, así que I0 sirve también para medir. El procedimiento es:

1. Durante I0, anotar las horas de cada sesión de trabajo.
2. Al cerrar I0, contar las líneas reales de I0 con la misma regla de la sección 7.2.
3. Calcular la constante local: A local = PM real / (KSLOC real^1.0833 × 0.680).
4. Volver a estimar I1 a I3 con la A local y actualizar esta sección.
5. Si la proyección sigue pasando de 12 meses con la dedicación disponible, mover a I4 los Should de I2 en este orden: RF-18, RF-39, RF-34, RF-13, RF-11 y RF-29.

**Resultado (28 de diciembre de 2026).** El código lo escribe un asistente de IA (Claude). Las horas del desarrollador son de revisión y decisión, no de programación; el tiempo del asistente no se cuenta. COCOMO II supone que las personas escriben el código, y por eso la productividad difiere tanto del modelo original. La constante local mide esta forma de trabajo y no sirve para comparar con otros equipos.

Líneas con código entregadas en `main` al cerrar I0, sin líneas vacías ni comentarios. No se cuentan el código generado, los textos traducidos, la configuración ni los archivos de datos:

| Parte | Producción | Pruebas |
| --- | --- | --- |
| App | 1,117 | 1,196 |
| Motor | 907 | 1,124 |
| Herramientas (diccionario y vectores) | 991 | 714 |
| Functions (código compartido) | 135 | 91 |
| **Total** | **3,150** | **3,125** |

La estimación daba a I0 el 30.5 % de 10.075 KSLOC: 3,072 líneas de producción. El resultado es un 3 % mayor. El tamaño se estimó bien; lo que cambió es el esfuerzo.

A local = (9 / 152) / (3.150^1.0833 × 0.680) = **0.0251**, contra 2.94 del modelo. Las 9 horas incluyen este documento y la instalación de Android Studio, así que la fase de inicio ya no se suma aparte.

| Concepto | Antes | Después |
| --- | --- | --- |
| Tamaño de I0 a I2 | 10.08 KSLOC | 10.15 KSLOC |
| Constante A | 2.94 | 0.0251 |
| Gasto mensual | — | MXN 350 (Claude) |
| I0, con la fase de inicio | 1,355 h | 9 h (reales) |
| I1 Multijugador en vivo | 1,650 h | 15 h |
| I2 Monetización y pulido | 931 h | 8 h |
| I3 Prueba cerrada y lanzamiento | 446 h | 4 h |
| **Total** | **4,381 h (28.82 PM)** | **36 h (0.236 PM)** |

Límites de esta proyección:

- Sale de un solo incremento. Cada hora de más o de menos en I0 mueve el total unas 4 horas. Se repite al cerrar I1.
- I1 e I3 tienen trabajo que no depende de las líneas de código: configurar Firebase, probar con dos teléfonos, conseguir testers y preparar la ficha de la tienda. Sus horas son un mínimo.
- El calendario ya no lo fija el esfuerzo: la prueba cerrada de I3 dura al menos 14 días.

La proyección no pasa de 12 meses, así que ningún Should de I2 se mueve a I4 (paso 5, R-06).

## 8. Gestión de riesgos

De 18 riesgos identificados, cinco tienen exposición alta. El mayor no es técnico: que no haya jugadores conectados al mismo tiempo (R-01), y por eso el bot entra desde I0. Los riesgos técnicos grandes (licencias, memoria y tamaño del diccionario) también se atacan en I0, antes de invertir en el multijugador.

### 8.1 Proceso

1. **Identificar:** al inicio del proyecto y en cada retrospectiva se agregan los riesgos nuevos.
2. **Analizar:** a cada riesgo se le asigna una probabilidad (P) y un impacto (I) de 1 a 5. La exposición es P × I.
3. **Planear:** cada riesgo tiene una mitigación (reduce P o I desde ya), un disparador (la señal de que está ocurriendo) y una contingencia (qué hacer si ocurre).
4. **Monitorear:** en cada retrospectiva se revisan los disparadores. Al cerrar cada incremento se recalculan P e I y se cierran los riesgos que ya no aplican.

Con exposición alta (15 a 25) se actúa en la iteración en curso. La media (8 a 14) se vigila en cada iteración y la baja (1 a 7) se revisa al cerrar cada incremento. Probabilidad 1 es menos de 10 % y 5 es más de 70 %. Impacto 1 es una molestia y 5 pone en riesgo todo el proyecto.

### 8.2 Matriz de probabilidad e impacto

*Chart: Matriz de probabilidad e impacto de los riesgos (registro de riesgos de la sección 8.3 · 18 riesgos)*

Exposición = probabilidad × impacto, cada uno en escala de 1 a 5\
Probabilidad (1 = muy baja, 5 = muy alta)\
Impacto (1 = menor, 5 = grave)\
Alta (15 a 25) · Media (8 a 14) · Baja (1 a 7)

### 8.3 Registro de riesgos

Ordenado de mayor a menor exposición (Exp.). El responsable de todos los riesgos es el desarrollador.

| ID | Riesgo | P | I | Exp. | Mitigación | Disparador → contingencia |
| --- | --- | --- | --- | --- | --- | --- |
| R-01 | Falta de jugadores: sin rivales conectados al mismo tiempo, el juego no retiene | 4 | 5 | 20 | Bot desde I0 (siempre hay rival, también sin cuenta); retos por apodo; rival al azar con respaldo del bot; ficha de la tienda en es y en | Menos de 100 instalaciones el primer mes o retención al día 1 menor a 25 % → mejorar la ficha de la tienda; adelantar el modo asíncrono |
| R-02 | Ingresos menores a lo esperado | 4 | 4 | 16 | Fichas de pista por anuncio como núcleo; mediación de anuncios; precios por país; marketing en EE. UU. | eCPM promedio menor a USD 3 a los 2 meses → ajustar frecuencia con Remote Config; probar suscripción y cosméticos |
| R-06 | El esfuerzo real supera el estimado | 4 | 4 | 16 | Registro de horas; recalibración de COCOMO en H0 | Desviación mayor a 20 % en I0 → mover los Should de I2 a I4 (sección 7.7) |
| R-03 | Una lista de palabras o de frecuencias no permite uso comercial | 3 | 5 | 15 | Verificar cada licencia antes de usarla; preferir dominio público o licencias permisivas; registrarlas (RNF-12) | Licencia no comercial, ambigua o ausente → sustituir esa lista por otra fuente |
| R-07 | Abandono por cansancio o falta de tiempo (una sola persona) | 3 | 5 | 15 | Iteraciones cortas con algo visible; publicar cuanto antes; todo respaldado en GitHub | Dos iteraciones seguidas sin avance → recortar alcance al mínimo publicable |
| R-08 | Google Play rechaza el acceso a producción | 3 | 4 | 12 | Reclutar 15 a 20 testers antes de empezar; responder el cuestionario con detalle | Menos de 13 testers activos a mitad de la prueba → sumar testers; si se rechaza, repetir los 14 días |
| R-12 | El diccionario rechaza palabras comunes o acepta rarezas | 4 | 3 | 12 | Fuentes de calidad; reporte de palabras (RF-21) | Más de 5 reportes válidos por semana → publicar una versión corregida del diccionario |
| R-17 | La latencia, una desconexión o dos escrituras que compiten arruinan la partida en vivo | 3 | 4 | 12 | Contador `seq` y límites sin traslape (JR-10, JR-17); corrección del reloj del teléfono (RF-37); pruebas con red lenta y en el límite exacto (RNF-04, RNF-09) | Percentil 95 mayor a 1 s → mover el estado de la partida en vivo a Firebase Realtime Database |
| R-09 | Incumplir políticas de anuncios, privacidad o datos | 2 | 5 | 10 | Consentimiento UMP; nunca anuncios durante el turno; política de privacidad; anuncios de prueba en desarrollo; el bot siempre identificado | Aviso de Google Play o AdMob → corregir en menos de 7 días y apelar |
| R-04 | El diccionario ocupa más de 40 MB de memoria | 3 | 3 | 9 | Estructura compacta medida en I0 (RNF-03) | Medición mayor a 40 MB → cargar las palabras por letra inicial bajo demanda |
| R-15 | Llevar la app a iOS cuesta más de lo previsto | 3 | 3 | 9 | Solo paquetes multiplataforma; compilación iOS por incremento (RNF-17) | La compilación iOS falla → corregir en ese mismo incremento |
| R-16 | Retenciones o problemas fiscales con los pagos | 3 | 3 | 9 | Formulario W-8BEN con tratado antes del primer pago; alta en el SAT con un contador | Retención en un pago → corregir el formulario y pedir el reembolso |
| R-18 | La app, el diccionario y la Cloud Function normalizan o buscan distinto, y una palabra vale en un lado y no en otro | 3 | 3 | 9 | Una sola función de normalización en Dart para la app y la herramienta de preparación (JR-03, RF-38); casos de prueba compartidos entre Dart y TypeScript (RNF-19, RNF-20); un solo generador y una sola semilla guardada (JR-18) | Un caso compartido falla, o hay reportes de palabras válidas rechazadas → no publicar hasta corregir |
| R-10 | Costo inesperado de Firebase | 2 | 4 | 8 | Alerta de USD 10 para todo el proyecto; tope mensual de USD 3 para Cloud Functions, que las pausa al llegar (en vista previa y con minutos de retraso); máximo 2 instancias por función, 0 en espera y 30 s por llamada; límite de lecturas por jugada (RNF-07); reglas que limitan qué lee y escribe cada jugador, porque Firestore no tiene tope de gasto; App Check; una partida en vivo por jugador (RF-09) | Alerta de presupuesto de USD 10 → desactivar el juego en línea con Remote Config; contra el bot se sigue jugando |
| R-14 | Cambios de plataforma (nivel de API, Flutter, paquetes) | 4 | 2 | 8 | Actualizar dependencias en cada incremento; integración continua | Aviso de Google Play → actualizar antes de su fecha límite |
| R-05 | La descarga pasa de 30 MB | 2 | 3 | 6 | Diccionarios comprimidos; Android App Bundle | Medición mayor a 30 MB → descargar las listas en el primer inicio |
| R-11 | Trampas con una app modificada (los buscadores de palabras externos no se pueden impedir) | 3 | 2 | 6 | Reglas de Firestore con hora del servidor; opciones de letra deterministas (JR-02); doble validación y arbitraje (RF-18, RF-39); App Check | Reportes de trampa → bloquear cuentas (RF-35) |
| R-13 | Apodos ofensivos o acoso con retos | 3 | 2 | 6 | Filtro de groserías en apodos (RF-02); reportar y bloquear (RF-41); términos de uso (RF-42) | Reportes → bloquear el apodo (RF-35) |

## 9. Próximos pasos y control de versiones

Lo siguiente es cerrar las decisiones abiertas y empezar I0 con el registro de horas activo desde la primera sesión.

- [ ] Revisar y cerrar las decisiones abiertas de la sección 3.3.
- [ ] Confirmar que la cuenta de desarrollador de Google Play esté pagada y verificada.
- [ ] Crear el repositorio en GitHub y un tablero con una tarjeta por cada RF y RNF.
- [ ] Escribir primero la función de normalización y su tabla de pruebas (JR-03, RNF-20): el motor y la herramienta de preparación dependen de ella.
- [ ] Elegir las listas de palabras (español, inglés, nombres) y la de frecuencias, y verificar sus licencias (R-03).
- [ ] Hacer el prototipo del diccionario compacto y medir memoria, carga y tamaño (R-04, R-05).
- [ ] Empezar a reclutar de 15 a 20 testers para la prueba cerrada (R-08).

| Versión | Fecha | Cambios |
| --- | --- | --- |
| 0.17 | 31 de diciembre de 2026 | Edad mínima de 13 años para crear una cuenta, con 24 horas de espera en el teléfono si no se cumple, y registro de cada versión aceptada de los términos (RF-42, RNF-11); el filtro de apodos va en la app, con una lista básica en las reglas de Firestore, para no necesitar Cloud Functions (RF-02); el avatar tampoco se puede cambiar, y el apodo solo se corrige por correo (RF-02); la política de privacidad se actualiza antes de abrir el juego en línea (6.2); amigos, bloqueos y reportes por identificador interno, y reportes conservados 90 días (RF-04, RF-41) |
| 0.16 | 31 de diciembre de 2026 | Cuenta obligatoria para jugar en línea, con Google y, en iOS, Apple (RF-03, RF-40); el invitado juega solo contra el bot, sin cuenta anónima (RF-01, RF-08); retos por apodo en lugar de enlace (RF-06, RF-22, JR-19; RF-07 eliminado); borrar la cuenta pasa a I1 (RF-04); reglas del apodo, que no se puede cambiar (RF-02); reportar y bloquear jugadores (RF-41, R-13); términos de uso (RF-42); orden de publicación (6.2); límites de gasto en Firebase (R-10); datos que entrega el inicio de sesión (RNF-11, RNF-13); los prefijos de 2 letras salen de I4, porque ya existen (JR-09) |
| 0.15 | 28 de diciembre de 2026 | Dificultad progresiva: 1, 2 o hasta 3 letras y menos tiempo según las palabras jugadas (JR-04, JR-06, JR-07, JR-09, JR-15, 3.2 a 3.4); el bot ya no tiene niveles, mejora por etapas (JR-16, RF-14); letras resaltadas y aviso de etapa (RF-15); un solo archivo de configuración (RF-34) |
| 0.14 | 28 de diciembre de 2026 | El bot se llama Leo en la app y se identifica con un icono de robot, sin la palabra "bot" (JR-16) |
| 0.13 | 28 de diciembre de 2026 | Sin puntos ni límite de 60 palabras: gana quien conserve vidas (JR-13 eliminada, JR-14, JR-18, RF-15, 3.4); palabras de 1 y 2 letras, solo las revisadas (JR-04, 3.3); el bot y las pistas usan solo la lista común, sin las palabras que podrían molestarle a un niño y con 60 por letra como mínimo (JR-15, JR-16, 3.3); tasas de fallo del bot recalibradas; el diccionario ya no guarda la frecuencia (RF-38) |
| 0.12 | 28 de diciembre de 2026 | *Cadena de Palabras* es el nombre definitivo (1); identificador de la app: `com.jesuscalva.cadenadepalabras` (2.3) |
| 0.11 | 28 de diciembre de 2026 | COCOMO recalibrado con las 9 horas reales de I0: de 4,381 a 36 horas del desarrollador, porque el código lo escribe un asistente de IA (7, 7.7); suscripción de Claude, MXN 350 al mes (2.3, 7.6); *ñor* y *ñas* fuera del bot (3.3) |
| 0.10 | 28 de diciembre de 2026 | La partida contra el bot se pausa en segundo plano o con la pantalla apagada, y la app recuerda el último nivel (RF-14, JR-12); el bot y las pistas no usan palabras raras como *ños* (3.3) |
| 0.9 | 28 de diciembre de 2026 | Se elimina la partida entre dos personas en un mismo teléfono (RF-12) y su transición de 3 s; la pantalla de inicio queda con dos opciones (RF-08); I0 y H0 se cumplen con la partida contra el bot |
| 0.8 | 28 de diciembre de 2026 | El bot puede quedarse sin tiempo, con tasas configurables, y cada nivel elige distinto la palabra y la letra (JR-16, RF-34) |
| 0.7 | 27 de diciembre de 2026 | Infinitivos con -se: se aceptan las dos formas (3.3) |
| 0.6 | 27 de diciembre de 2026 | Partida local: transición de 3 s al pasar el teléfono (RF-12), margen de 0 s y reloj del teléfono (JR-10, 3.3); rendición también durante la elección de letra (3.4) |
| 0.5 | 27 de diciembre de 2026 | Respaldo del bot y las pistas con la palabra más frecuente del diccionario completo, que ahora guarda la frecuencia (JR-15, JR-16, RF-38); vocabulario sexual y temas delicados fuera del bot y las pistas (3.3); días, meses, idiomas y nacionalidades en inglés (3.3) |
| 0.4 | 27 de diciembre de 2026 | Campo `semilla` copiado del estado anterior a cada transición; algoritmo determinista compartido entre Dart y TypeScript (JR-18, mulberry32); mismo corte sin traslape para `pickDeadline`; ventana de presencia de 60 s tras aceptar un reto (JR-19); RF-22 avisa la aceptación; RF-23 pasa a Must |
| 0.3 | 27 de diciembre de 2026 | Máquina de estados de la partida (3.4); contador `seq` y límites de tiempo sin traslape; opciones de letra deterministas con `pickDeadline`; normalización propia en Dart; doble archivo de diccionario; corrección del reloj del teléfono; arbitraje sin detener la partida; RF-36 a RF-39, RNF-19 y RNF-20; riesgo R-18 |
| 0.2 | 8 de diciembre de 2026 | Modo en vivo contra reloj con hora del servidor; elección entre 4 letras; revisión de callejones sin salida; normalización NFC; fichas de pista; bot en el MVP; COCOMO recalculado (28.8 personas-mes); riesgo R-17 |
| 0.1 | 8 de diciembre de 2026 | Primera versión: requerimientos, ciclo de vida, estimación con COCOMO II y gestión de riesgos |
