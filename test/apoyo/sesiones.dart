import 'dart:async';

import 'package:cadena_de_palabras/cuenta/memoria_edad.dart';
import 'package:cadena_de_palabras/cuenta/sesion.dart';

const cuentaDePrueba = Cuenta(id: 'uid', correo: 'lupita@example.com');

/// Un servicio de cuentas en memoria.
class AutenticacionFalsa implements Autenticacion {
  final _cambios = StreamController<Cuenta?>.broadcast();

  /// La sesión guardada en el teléfono.
  final Cuenta? guardada;
  final bool disponible;

  /// Lo que pasa al entrar: una cuenta, o `null` si el jugador cancela.
  Cuenta? alEntrar = cuentaDePrueba;

  /// Si entrar y salir fallan, como sin conexión.
  bool falla = false;

  AutenticacionFalsa({this.guardada, this.disponible = true});

  @override
  Future<Stream<Cuenta?>> preparar() async {
    if (!disponible) throw StateError('sin configurar');
    return Stream.multi((salida) {
      salida.add(guardada);
      final suscripcion = _cambios.stream.listen(salida.add);
      salida.onCancel = suscripcion.cancel;
    });
  }

  @override
  Future<Cuenta?> entrarConGoogle() async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    if (falla) throw StateError('sin conexión');
    return alEntrar;
  }

  @override
  Future<void> salir() async {
    if (falla) throw StateError('sin conexión');
  }

  int borradas = 0;

  @override
  Future<void> borrarCuenta() async {
    if (falla) throw StateError('sin conexión');
    borradas++;
  }

  /// La sesión cambia por su cuenta: por ejemplo, si se borra desde otro lado.
  void cambiar(Cuenta? cuenta) => _cambios.add(cuenta);
}

/// Lo que recuerda el teléfono, en memoria.
class MemoriaFalsa implements MemoriaEdad {
  DateTime? intento;
  bool falla = false;

  @override
  Future<DateTime?> leer() async =>
      falla ? throw StateError('sin memoria') : intento;

  @override
  Future<void> guardar(DateTime? intento) async {
    if (falla) throw StateError('sin memoria');
    this.intento = intento;
  }
}

/// Una sesión que todavía no se inicia, para lo que no depende de ella.
Sesion sesionDePrueba() => Sesion(AutenticacionFalsa());
