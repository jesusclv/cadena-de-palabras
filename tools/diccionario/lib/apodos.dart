import 'conjugacion.dart';
import 'lectores.dart';
import 'preparacion.dart';

/// Las listas de exclusión que no se aceptan en un apodo (RF-02, R-13).
///
/// No están `infantiles.txt` (muerte, guerra) ni `raras.txt`: molestan en boca
/// del bot, pero no ofenden a nadie en un apodo.
const _listas = ['odio', 'groserias', 'sexual', 'sensibles'];
const _verbos = ['groserias_verbos', 'sexual_verbos', 'sensibles_verbos'];

/// El filtro de apodos, una palabra por línea y en orden. [leer] devuelve el
/// contenido de una lista de `exclusiones/`.
String filtroDeApodos(String Function(String nombre) leer) {
  final palabras = {
    for (final nombre in _listas) ...normalizarLista(leerLista(leer(nombre))),
    for (final nombre in _verbos)
      ...leerLista(leer(nombre)).expand(conjugarRegular),
  };
  return '${(palabras.toList()..sort()).join('\n')}\n';
}
