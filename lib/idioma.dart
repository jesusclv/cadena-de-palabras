/// Idioma de la interfaz (RF-28).
library;

import 'dart:ui';

/// Español si el idioma del sistema es español; inglés en cualquier otro caso.
///
/// [preferidos] son los idiomas del teléfono, en orden. Solo cuenta el primero:
/// un teléfono en francés con español de segunda opción muestra inglés. Se
/// conserva la región, para que fechas y números usen el formato local (RNF-15).
Locale idiomaDeInterfaz(List<Locale>? preferidos) {
  final sistema = preferidos?.firstOrNull;
  return switch (sistema?.languageCode) {
    'es' || 'en' => sistema!, // no-visible: códigos de idioma
    _ => const Locale('en'), // no-visible: código de idioma
  };
}
