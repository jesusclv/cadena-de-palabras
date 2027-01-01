import 'package:cadena_de_palabras/perfil/apodo.dart';
import 'package:cadena_de_palabras/perfil/perfil.dart';
import 'package:cadena_de_palabras/perfil/terminos.dart';

const perfilDePrueba = Perfil(apodo: 'Lupita22', avatar: .tortuga);

/// Perfiles en memoria.
class PerfilesFalsos implements Perfiles {
  final Map<String, Perfil> perfiles;

  /// Las cuentas que ya aceptaron la versión vigente de los términos.
  final Set<String> aceptaron;

  /// Las páginas que se abrieron, con su ruta.
  final abiertas = <String>[];

  /// Si todo falla, como sin conexión.
  bool falla = false;

  /// Si otra persona gana el apodo justo antes de guardarlo.
  bool seAdelantan = false;

  PerfilesFalsos({
    Map<String, Perfil>? perfiles,
    Iterable<String> aceptaron = const [],
  }) : perfiles = {...?perfiles},
       aceptaron = aceptaron.toSet();

  /// La cuenta de prueba ya puede jugar en línea.
  PerfilesFalsos.listos()
    : this(perfiles: {'uid': perfilDePrueba}, aceptaron: ['uid']);

  Future<T> _responder<T>(T Function() respuesta) async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    if (falla) throw StateError('sin conexión');
    return respuesta();
  }

  bool _libre(String apodo) => !perfiles.values.any(
    (p) => claveDelApodo(p.apodo) == claveDelApodo(apodo),
  );

  @override
  Future<Perfil?> leer(String uid) => _responder(() => perfiles[uid]);

  @override
  Future<bool> aceptoTerminos(String uid) =>
      _responder(() => aceptaron.contains(uid));

  @override
  Future<void> aceptarTerminos(String uid) =>
      _responder(() => aceptaron.add(uid));

  @override
  Future<bool> apodoLibre(String apodo) => _responder(() => _libre(apodo));

  @override
  Future<void> crear(String uid, Perfil perfil) => _responder(() {
    if (seAdelantan || !_libre(perfil.apodo)) throw const ApodoOcupado();
    perfiles[uid] = perfil;
  });

  @override
  Future<bool> abrir(PaginaLegal pagina, {required String idioma}) async {
    abiertas.add(pagina.ruta(idioma));
    return !falla;
  }
}
