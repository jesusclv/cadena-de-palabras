import 'package:flutter/foundation.dart';
import 'package:motor/motor.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/textos.dart';

/// Cómo se llama cada nivel en la interfaz (RF-14).
extension NombreDeNivel on NivelBot {
  String nombre(Textos textos) => switch (this) {
    NivelBot.facil => textos.nivelFacil,
    NivelBot.medio => textos.nivelMedio,
    NivelBot.dificil => textos.nivelDificil,
  };
}

/// Recuerda en el teléfono el último nivel elegido (RF-14).
class NivelGuardado {
  static const _clave = 'nivel_bot'; // no-visible: clave

  const NivelGuardado();

  /// El último nivel elegido, o fácil la primera vez. Si no se puede leer
  /// también es fácil: no poder recordarlo no debe impedir jugar.
  Future<NivelBot> leer() async {
    try {
      final nombre = await SharedPreferencesAsync().getString(_clave);
      return NivelBot.values.asNameMap()[nombre] ?? NivelBot.facil;
    } on Object catch (error, pila) {
      _informar(error, pila);
      return NivelBot.facil;
    }
  }

  Future<void> guardar(NivelBot nivel) async {
    try {
      await SharedPreferencesAsync().setString(_clave, nivel.name);
    } on Object catch (error, pila) {
      _informar(error, pila);
    }
  }

  void _informar(Object error, StackTrace pila) => FlutterError.reportError(
    FlutterErrorDetails(exception: error, stack: pila),
  );
}
