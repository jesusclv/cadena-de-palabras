import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:url_launcher/url_launcher.dart';

import 'apodo.dart';
import 'avatar.dart';
import 'perfil.dart';
import 'terminos.dart';

/// Perfiles en Firestore (RF-02, RF-42). Los permisos están en
/// `firestore.rules`.
///
/// Las escrituras van en transacciones porque, sin conexión, fallan en lugar de
/// quedarse esperando.
class PerfilesFirestore implements Perfiles {
  static const _espera = Duration(seconds: 15);

  FirebaseFirestore get _base => FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _jugador(String uid) =>
      _base.collection('jugadores').doc(uid); // no-visible: colección

  DocumentReference<Map<String, dynamic>> _apodo(String apodo) => _base
      .collection('apodos') // no-visible: colección
      .doc(claveDelApodo(apodo));

  DocumentReference<Map<String, dynamic>> _aceptacion(String uid) => _base
      .collection('cuentas') // no-visible: colección
      .doc(uid)
      .collection('aceptaciones') // no-visible: colección
      .doc(versionTerminos);

  @override
  Future<Perfil?> leer(String uid) async {
    final datos = (await _jugador(uid).get().timeout(_espera)).data();
    if (datos == null) return null;
    return Perfil(
      apodo: datos['apodo'] as String, // no-visible: campo
      avatar: Avatar.conNombre(datos['avatar']) ?? .gato, // no-visible: campo
    );
  }

  @override
  Future<bool> aceptoTerminos(String uid) async =>
      (await _aceptacion(uid).get().timeout(_espera)).exists;

  @override
  Future<void> aceptarTerminos(String uid) =>
      _base.runTransaction((transaccion) async {
        final referencia = _aceptacion(uid);
        // Si ya los aceptó en otro teléfono, vale la primera fecha.
        if ((await transaccion.get(referencia)).exists) return;
        transaccion.set(referencia, {
          'fecha': FieldValue.serverTimestamp(), // no-visible: campo
        });
      }, timeout: _espera);

  @override
  Future<bool> apodoLibre(String apodo) async =>
      !(await _apodo(apodo)
              .get(const GetOptions(source: .server))
              .timeout(_espera))
          .exists;

  @override
  Future<void> crear(String uid, Perfil perfil) =>
      _base.runTransaction((transaccion) async {
        final reserva = _apodo(perfil.apodo);
        if ((await transaccion.get(reserva)).exists) throw const ApodoOcupado();
        transaccion
          ..set(reserva, {'uid': uid}) // no-visible: campo
          ..set(_jugador(uid), {
            'apodo': perfil.apodo, // no-visible: campo
            'clave': claveDelApodo(perfil.apodo), // no-visible: campo
            'avatar': perfil.avatar.name, // no-visible: campo
            'creado': FieldValue.serverTimestamp(), // no-visible: campo
          });
      }, timeout: _espera);

  @override
  Future<bool> abrir(PaginaLegal pagina, {required String idioma}) => launchUrl(
    Uri.https(
      '${Firebase.app().options.projectId}.web.app', // no-visible: dirección
      pagina.ruta(idioma),
    ),
    mode: .externalApplication,
  );
}
