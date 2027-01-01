/// El perfil público del jugador (RF-02) y los términos que aceptó (RF-42), sin
/// saber dónde se guardan.
library;

import 'avatar.dart';
import 'terminos.dart';

/// Lo único que ven los demás jugadores (RNF-11).
final class Perfil {
  final String apodo;
  final Avatar avatar;

  const Perfil({required this.apodo, required this.avatar});
}

/// Otra cuenta ya tiene ese apodo.
final class ApodoOcupado implements Exception {
  const ApodoOcupado();
}

/// Guarda y busca perfiles por el identificador interno de la cuenta, nunca por
/// el apodo. Todo lanza un error si no hay conexión.
abstract interface class Perfiles {
  /// `null` si la cuenta todavía no tiene perfil.
  Future<Perfil?> leer(String uid);

  /// Si aceptó la versión vigente, [versionTerminos].
  Future<bool> aceptoTerminos(String uid);

  /// Guarda la versión vigente y la hora del servidor.
  Future<void> aceptarTerminos(String uid);

  Future<bool> apodoLibre(String apodo);

  /// Guarda el perfil para siempre. Lanza [ApodoOcupado] si alguien se adelantó.
  Future<void> crear(String uid, Perfil perfil);

  /// Abre una página pública en el navegador. Devuelve si se pudo.
  Future<bool> abrir(PaginaLegal pagina, {required String idioma});
}
