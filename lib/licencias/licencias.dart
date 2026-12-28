/// Licencias de las fuentes del diccionario (RNF-12). Los textos aprobados están
/// en `docs/licencias_diccionario.md`.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../idioma.dart';
import '../l10n/textos.dart';

const _rutaScowl = 'assets/licencias/scowl.txt'; // no-visible: ruta

/// Agrega las licencias a la pantalla que Flutter arma con [LicenseRegistry].
/// Los textos se leen cada vez que se abre, en el idioma de ese momento.
void registrarLicencias(AssetBundle paquete) =>
    LicenseRegistry.addLicense(() => licenciasDelDiccionario(paquete));

Stream<LicenseEntry> licenciasDelDiccionario(AssetBundle paquete) async* {
  final textos = lookupTextos(
    idiomaDeInterfaz(WidgetsBinding.instance.platformDispatcher.locales),
  );
  // El texto de SCOWL se muestra completo y sin traducir. El aviso de versión
  // modificada va aparte, bajo el mismo título.
  final scowl = await paquete.loadString(_rutaScowl, cache: false);
  for (final (titulo, texto) in [
    (textos.licenciaScowlTitulo, textos.licenciaScowlAviso),
    (textos.licenciaScowlTitulo, scowl),
    (textos.licenciaIneTitulo, textos.licenciaIne),
    (textos.licenciaFrecuenciaTitulo, textos.licenciaFrecuencia),
    (textos.licenciaCortesiaTitulo, textos.licenciaCortesia),
  ]) {
    yield LicenseEntryWithLineBreaks([titulo], texto);
  }
}
