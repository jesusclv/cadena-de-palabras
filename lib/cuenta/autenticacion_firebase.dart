import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'sesion.dart';

/// Si el jugador cerró la ventana de Google.
///
/// Android también responde «cancelado» cuando no hay internet o falta registrar
/// la huella SHA-1, con otra descripción: «Account reauth failed». Ante la duda
/// no es una cancelación, para que la app avise en vez de quedarse callada.
@visibleForTesting
bool canceloElJugador(GoogleSignInException error) =>
    error.code == GoogleSignInExceptionCode.canceled &&
    (error.description ?? '').toLowerCase().contains('cancel'); // no-visible: descripción de Android

/// Cuentas de Google con Firebase Authentication (RF-03).
///
/// Los datos del proyecto salen de `android/app/google-services.json`, que no
/// está en el repositorio. iOS se configura en I5, junto con Apple (RF-40).
class AutenticacionFirebase implements Autenticacion {
  Future<void>? _googleListo;

  @override
  Future<Stream<Cuenta?>> preparar() async {
    if (defaultTargetPlatform != TargetPlatform.android) {
      throw UnsupportedError('$defaultTargetPlatform');
    }
    await Firebase.initializeApp();
    return FirebaseAuth.instance.authStateChanges().map(_cuenta);
  }

  @override
  Future<Cuenta?> entrarConGoogle() async {
    try {
      final entrada = await FirebaseAuth.instance.signInWithCredential(
        await _pedirCuentaDeGoogle(),
      );
      return _cuenta(entrada.user);
    } on GoogleSignInException catch (error) {
      debugPrint('$error');
      if (canceloElJugador(error)) return null;
      rethrow;
    }
  }

  Future<AuthCredential> _pedirCuentaDeGoogle() async {
    await (_googleListo ??= GoogleSignIn.instance.initialize());
    final deGoogle = await GoogleSignIn.instance.authenticate();
    return GoogleAuthProvider.credential(
      idToken: deGoogle.authentication.idToken,
    );
  }

  @override
  Future<void> salir() async {
    await FirebaseAuth.instance.signOut();
    // Para que la próxima vez pregunte con qué cuenta entrar.
    await (_googleListo ??= GoogleSignIn.instance.initialize());
    await GoogleSignIn.instance.signOut();
  }

  @override
  Future<void> borrarCuenta() async {
    final usuario = FirebaseAuth.instance.currentUser;
    try {
      await usuario?.delete();
    } on FirebaseAuthException catch (error) {
      if (error.code != 'requires-recent-login') rethrow; // no-visible: código
      // Si entró hace rato, Firebase exige que confirme que es él.
      await usuario?.reauthenticateWithCredential(await _pedirCuentaDeGoogle());
      await usuario?.delete();
    }
    await salir();
  }

  static Cuenta? _cuenta(User? usuario) =>
      usuario == null ? null : Cuenta(id: usuario.uid, correo: usuario.email);
}
