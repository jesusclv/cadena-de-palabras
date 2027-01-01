/// Reglas del apodo (RF-02, R-13). `firestore.rules` las repite con una lista de
/// groserías más corta; los casos compartidos están en `test_vectors/apodos.json`.
library;

const minimoDelApodo = 3;
const maximoDelApodo = 16;

final _permitidos = RegExp(r'^[a-zA-ZñÑ0-9_]+$'); // no-visible: expresión

/// Lo que nunca puede aparecer en un apodo, ni como parte de otra palabra. Son
/// las mismas raíces que revisa `firestore.rules`: si cambias unas, cambia las
/// otras.
const raicesProhibidas = [
  'mierda', // no-visible: filtro
  'pendej', // no-visible: filtro
  'cabron', // no-visible: filtro
  'maricon', // no-visible: filtro
  'chingad', // no-visible: filtro
  'culero', // no-visible: filtro
  'fuck', // no-visible: filtro
  'shit', // no-visible: filtro
  'bitch', // no-visible: filtro
  'cunt', // no-visible: filtro
  'nigg', // no-visible: filtro
  'faggot', // no-visible: filtro
  'whore', // no-visible: filtro
  'hitler', // no-visible: filtro
  'nazi', // no-visible: filtro
  'porn', // no-visible: filtro
  'violador', // no-visible: filtro
];

/// Raíces cortas que sí forman parte de palabras comunes (diputado, computadora):
/// solo se buscan dentro de lo que no está en el diccionario.
const _raicesCortas = ['puto', 'puta', 'joto']; // no-visible: filtro

/// Nombres comunes que contienen una palabra prohibida y no están en el
/// diccionario.
const _inocentes = ['vergara']; // no-visible: filtro

/// A partir de esta longitud, una palabra prohibida también se busca dentro de
/// otra. Las más cortas coinciden con demasiadas palabras inocentes.
const _minimoDentro = 5;

/// Números que se usan en lugar de una letra.
const _cifras = {
  '0': 'o', // no-visible: filtro
  '1': 'i', // no-visible: filtro
  '3': 'e', // no-visible: filtro
  '4': 'a', // no-visible: filtro
  '5': 's', // no-visible: filtro
  '7': 't', // no-visible: filtro
};

final _numeros = RegExp('[0-9]');
final _separadores = RegExp('[_0-9]+');
final _bordes = RegExp(r'^[0-9]+|[0-9]+$');

/// Por qué no se acepta un apodo.
enum MotivoApodo { corto, largo, caracteres, noPermitido }

/// Con lo que se compara: dos apodos que solo cambian en mayúsculas son el mismo.
String claveDelApodo(String apodo) => apodo.toLowerCase();

/// Une la n y la tilde que algunos teclados escriben por separado.
String limpiarApodo(String texto) => texto
    .trim()
    .replaceAll('n\u0303', 'ñ') // no-visible: letra
    .replaceAll('N\u0303', 'Ñ'); // no-visible: letra

/// Filtro de groserías de los apodos, con las listas que ya revisó el
/// desarrollador (`assets/diccionario/apodos.txt`).
class FiltroApodos {
  final Set<String> _prohibidas;
  final List<String> _dentro;
  final bool Function(String) _esPalabra;

  /// [esPalabra] evita rechazar palabras comunes que contienen una prohibida.
  FiltroApodos(Iterable<String> prohibidas, {bool Function(String)? esPalabra})
    : _prohibidas = prohibidas.toSet(),
      _dentro = [
        ..._raicesCortas,
        ...prohibidas.where((p) => p.length >= _minimoDentro),
      ],
      _esPalabra = esPalabra ?? ((_) => false);

  /// `null` si el apodo se puede usar.
  MotivoApodo? revisar(String apodo) {
    if (apodo.isNotEmpty && !_permitidos.hasMatch(apodo)) return .caracteres;
    if (apodo.length < minimoDelApodo) return .corto;
    if (apodo.length > maximoDelApodo) return .largo;
    return _permite(claveDelApodo(apodo)) ? null : .noPermitido;
  }

  bool _permite(String clave) {
    if (raicesProhibidas.any(clave.contains)) return false;
    // «put0» se lee «puto».
    String leer(String texto) =>
        texto.replaceAllMapped(_numeros, (m) => _cifras[m[0]] ?? m[0]!);
    final leida = leer(clave);
    // Entero, aunque lleve guiones en medio: «p_u_t_o».
    for (final junto in [clave, leida]) {
      if (_prohibidas.contains(junto.replaceAll(_separadores, ''))) {
        return false;
      }
    }
    final exactas = [...clave.split(_separadores), ...leida.split('_')];
    if (exactas.any(_prohibidas.contains)) return false;
    final partes = [
      ...clave.split(_separadores),
      // Un número en la orilla casi nunca es una letra: «computadora0».
      for (final parte in clave.split('_')) leer(parte.replaceAll(_bordes, '')),
    ];
    return partes.every(
      (parte) => _esPalabra(parte) || _inocentes.contains(parte)
          ? !_prohibidas.contains(parte)
          : !_dentro.any(parte.contains),
    );
  }
}
