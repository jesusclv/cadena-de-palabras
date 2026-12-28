import 'package:motor/motor.dart';

import '../l10n/textos.dart';

/// Cómo se llama cada nivel en la interfaz (RF-14).
extension NombreDeNivel on NivelBot {
  String nombre(Textos textos) => switch (this) {
    NivelBot.facil => textos.nivelFacil,
    NivelBot.medio => textos.nivelMedio,
    NivelBot.dificil => textos.nivelDificil,
  };
}
