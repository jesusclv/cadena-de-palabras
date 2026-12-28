import 'package:motor/motor.dart';

/// Diccionario falso para las pruebas, con palabras escritas a mano (R-03).
///
/// Une las listas sin repetidas (JR-05) y exige lo que promete [Diccionario]:
/// lanza [ArgumentError] si una palabra no es válida o es muy corta.
class DiccionarioEnMemoria implements Diccionario {
  final List<String> _palabras;

  DiccionarioEnMemoria(Iterable<String> palabras)
      : _palabras = {for (final palabra in palabras) _preparar(palabra)}.toList();

  static String _preparar(String original) {
    final palabra = normalizar(original);
    if (palabra == null || palabra.length < longitudMinima) {
      throw ArgumentError.value(original, 'palabras', 'no cabe en el diccionario');
    }
    return palabra;
  }

  @override
  bool contiene(String palabra) => _palabras.contains(palabra);

  @override
  int contarPorInicial(String letra) =>
      _palabras.where((palabra) => palabra.startsWith(letra)).length;
}
