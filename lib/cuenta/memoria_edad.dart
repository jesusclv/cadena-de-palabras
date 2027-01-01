import 'package:shared_preferences/shared_preferences.dart';

/// Recuerda en el teléfono cuándo alguien no cumplió la edad mínima (RF-42).
/// Nunca la fecha de nacimiento.
abstract interface class MemoriaEdad {
  Future<DateTime?> leer();

  /// Con `null` borra el recuerdo.
  Future<void> guardar(DateTime? intento);
}

class MemoriaEdadEnTelefono implements MemoriaEdad {
  static const _clave = 'intentoSinEdad'; // no-visible: clave

  late final _datos = SharedPreferencesAsync();

  @override
  Future<DateTime?> leer() async {
    final intento = await _datos.getInt(_clave);
    return intento == null ? null : .fromMillisecondsSinceEpoch(intento);
  }

  @override
  Future<void> guardar(DateTime? intento) => intento == null
      ? _datos.remove(_clave)
      : _datos.setInt(_clave, intento.millisecondsSinceEpoch);
}
