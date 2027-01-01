/// La sesión del jugador (RF-01, RF-03), sin saber quién la verifica.
library;

import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';

import 'memoria_edad.dart';

/// Cuánto espera un teléfono para pedir otra cuenta después de que alguien no
/// cumplió la edad mínima (RF-42).
const esperaPorEdadMinima = Duration(hours: 24);

/// Quién inició sesión. Son datos privados: solo los ve el propio jugador
/// (RNF-11).
final class Cuenta {
  final String id;

  /// Para que el jugador sepa con cuál de sus cuentas entró.
  final String? correo;

  const Cuenta({required this.id, this.correo});
}

/// Lo que hace el servicio que verifica las cuentas.
abstract interface class Autenticacion {
  /// Prepara el servicio y entrega la cuenta actual, o `null`, y cada cambio.
  /// Lanza un error si esta versión de la app no lo tiene configurado.
  Future<Stream<Cuenta?>> preparar();

  /// Devuelve `null` si el jugador canceló.
  Future<Cuenta?> entrarConGoogle();

  Future<void> salir();

  /// Borra la cuenta actual del servicio y cierra la sesión.
  Future<void> borrarCuenta();
}

sealed class EstadoSesion {
  const EstadoSesion();
}

/// Todavía no se sabe si hay una sesión guardada.
final class SesionPorSaber extends EstadoSesion {
  const SesionPorSaber();
}

/// Es un invitado: solo juega contra el bot (RF-01).
final class SinSesion extends EstadoSesion {
  const SinSesion();
}

final class ConSesion extends EstadoSesion {
  final Cuenta cuenta;

  const ConSesion(this.cuenta);
}

/// El servicio no se pudo preparar. Contra el bot se juega igual.
final class SesionNoDisponible extends EstadoSesion {
  const SesionNoDisponible();
}

/// Cómo terminó un intento de iniciar sesión.
enum ResultadoEntrada { entro, cancelo, fallo }

/// Sabe si hay sesión y avisa a la interfaz cuando cambia.
class Sesion extends ChangeNotifier {
  final Autenticacion _autenticacion;
  final MemoriaEdad? _memoria;
  DateTime? _intentoSinEdad;
  EstadoSesion _estado = const SesionPorSaber();
  StreamSubscription<Cuenta?>? _cambios;
  bool _ocupada = false;

  Sesion(this._autenticacion, {this._memoria});

  EstadoSesion get estado => _estado;

  /// Si está entrando o saliendo.
  bool get ocupada => _ocupada;

  /// Si hace poco alguien no cumplió la edad mínima en este teléfono: no se puede
  /// probar enseguida con otra fecha (RF-42). Cambiar la hora tampoco sirve.
  bool get esperaPorEdad => switch (_intentoSinEdad) {
    null => false,
    final intento =>
      clock.now().difference(intento).abs() < esperaPorEdadMinima,
  };

  /// Empieza la espera de [esperaPorEdad].
  Future<void> recordarSinEdad() => _recordar(clock.now());

  Future<void> _recordar(DateTime? intento) async {
    _intentoSinEdad = intento;
    notifyListeners();
    try {
      await _memoria?.guardar(intento);
    } on Object catch (error) {
      debugPrint('$error'); // Vale al menos hasta cerrar la app.
    }
  }

  /// Busca la sesión guardada en el teléfono. Se llama una sola vez.
  Future<void> iniciar() async {
    try {
      _intentoSinEdad = await _memoria?.leer();
    } on Object catch (error) {
      debugPrint('$error');
    }
    if (_intentoSinEdad != null && !esperaPorEdad) await _recordar(null);
    try {
      final cambios = await _autenticacion.preparar();
      _cambios = cambios.listen(_recibir);
    } on Object catch (error) {
      debugPrint('$error'); // Falta google-services.json, por ejemplo.
      _estado = const SesionNoDisponible();
      notifyListeners();
    }
  }

  Future<ResultadoEntrada> entrarConGoogle() async {
    if (_ocupada || esperaPorEdad) return ResultadoEntrada.cancelo;
    _ocupar(true);
    try {
      final cuenta = await _autenticacion.entrarConGoogle();
      if (cuenta == null) return ResultadoEntrada.cancelo;
      _recibir(cuenta);
      return ResultadoEntrada.entro;
    } on Object catch (error) {
      debugPrint('$error');
      return ResultadoEntrada.fallo;
    } finally {
      _ocupar(false);
    }
  }

  /// El jugador vuelve a ser un invitado. Devuelve si se pudo.
  Future<bool> salir() async {
    if (_ocupada) return false;
    _ocupar(true);
    try {
      await _autenticacion.salir();
      _recibir(null);
      return true;
    } on Object catch (error) {
      debugPrint('$error');
      return false;
    } finally {
      _ocupar(false);
    }
  }

  /// Borra la cuenta recién creada de quien no tiene la edad mínima (RF-42).
  /// Todavía no tiene perfil ni otros datos. Devuelve si se pudo.
  Future<bool> descartarCuentaNueva() async {
    if (_ocupada) return false;
    _ocupar(true);
    try {
      await _autenticacion.borrarCuenta();
      _recibir(null);
      return true;
    } on Object catch (error) {
      debugPrint('$error');
      return false;
    } finally {
      _ocupar(false);
    }
  }

  void _recibir(Cuenta? cuenta) {
    _estado = cuenta == null ? const SinSesion() : ConSesion(cuenta);
    notifyListeners();
  }

  void _ocupar(bool ocupada) {
    _ocupada = ocupada;
    notifyListeners();
  }

  @override
  void dispose() {
    unawaited(_cambios?.cancel());
    super.dispose();
  }
}
