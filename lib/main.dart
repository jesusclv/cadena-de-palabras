import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'app.dart';
import 'cuenta/autenticacion_firebase.dart';
import 'cuenta/memoria_edad.dart';
import 'cuenta/sesion.dart';
import 'diccionario/carga_diccionario.dart';
import 'licencias/licencias.dart';
import 'perfil/perfiles_firestore.dart';

void main() {
  final carga = CargaDiccionario(() => leerDiccionarios(rootBundle));
  final sesion = Sesion(
    AutenticacionFirebase(),
    memoria: MemoriaEdadEnTelefono(),
  );
  registrarLicencias(rootBundle);
  runApp(
    CadenaDePalabras(
      carga: carga,
      sesion: sesion,
      perfiles: PerfilesFirestore(),
    ),
  );
  // Primero se ve la app, después se carga el diccionario (RF-25, RNF-01) y al
  // final se busca la sesión: contra el bot no hace falta (RF-01).
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    await carga.iniciar();
    await sesion.iniciar();
  });
}
