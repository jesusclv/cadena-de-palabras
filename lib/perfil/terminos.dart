/// Términos de uso, política de privacidad y edad mínima (RF-42).
library;

/// La versión vigente de los términos y de la política de privacidad. Al subirla
/// hay que cambiarla también en `firestore.rules`, y la app los pide de nuevo.
const versionTerminos = '1';

/// Edad mínima para crear una cuenta. Contra el bot no se pide.
const edadMinima = 13;

/// Si quien nació en [nacimiento] ya cumplió [edadMinima] en [hoy].
bool tieneEdadMinima(DateTime nacimiento, {required DateTime hoy}) => !DateTime(
  nacimiento.year + edadMinima,
  nacimiento.month,
  nacimiento.day,
).isAfter(hoy);

/// Las páginas públicas de la carpeta `paginas/`, en español y en inglés.
enum PaginaLegal {
  terminos(es: 'terminos', en: 'en/terms'), // no-visible: rutas
  privacidad(es: 'privacidad', en: 'en/privacy'); // no-visible: rutas

  final String es;
  final String en;

  const PaginaLegal({required this.es, required this.en});

  String ruta(String idioma) => idioma == 'es' ? es : en; // no-visible: código
}
