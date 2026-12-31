import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'sesion.dart';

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
      await (_googleListo ??= GoogleSignIn.instance.initialize());
      final deGoogle = await GoogleSignIn.instance.authenticate();
      final credencial = GoogleAuthProvider.credential(
        idToken: deGoogle.authentication.idToken,
      );
      final entrada = await FirebaseAuth.instance.signInWithCredential(
        credencial,
      );
      return _cuenta(entrada.user);
    } on GoogleSignInException catch (error) {
      // Android también dice «cancelado» si falta registrar la huella SHA-1.
      debugPrint('$error');
      if (error.code == GoogleSignInExceptionCode.canceled) return null;
      rethrow;
    }
  }

  @override
  Future<void> salir() async {
    await FirebaseAuth.instance.signOut();
    // Para que la próxima vez pregunte con qué cuenta entrar.
    await (_googleListo ??= GoogleSignIn.instance.initialize());
    await GoogleSignIn.instance.signOut();
  }

  static Cuenta? _cuenta(User? usuario) =>
      usuario == null ? null : Cuenta(id: usuario.uid, correo: usuario.email);
}
