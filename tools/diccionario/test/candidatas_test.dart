import 'package:motor/motor.dart';
import 'package:preparar_diccionario/candidatas.dart';
import 'package:preparar_diccionario/ngram.dart';
import 'package:test/test.dart';

/// RF-38: palabras que faltan, para revisión.
void main() {
  test('reconoce verbos con pronombres pegados', () {
    bool existe(String p) =>
        const {'decir', 'haciendo', 'ver', 'mole', 'compra'}.contains(p);
    for (final palabra in ['decirle', 'decirselo', 'haciendose', 'verlas', 'vernos']) {
      expect(llevaPronombre(palabra, existe), isTrue, reason: palabra);
    }
    for (final palabra in ['molestar', 'moles', 'comprase', 'tirano', 'verde']) {
      expect(llevaPronombre(palabra, existe), isFalse, reason: palabra);
    }
  });

  test('omite las conocidas, las excluidas, las raras y los nombres', () {
    final diccionario = DiccionarioCompacto(
        codificarDiccionario({'casa': nivelMinimo}, version: 1));
    final candidatas = palabrasCandidatas(const [
      Frecuencia('casa', 'casa', 900, 0),
      Frecuencia('tirano', 'tirano', 800, 100),
      Frecuencia('insulto', 'insulto', 700, 0),
      Frecuencia('alemania', 'alemania', 600, 9000),
      Frecuencia('rara', 'rara', 5, 0),
    ], diccionario: diccionario, excluidas: {'insulto'}, minimo: 100);
    expect(candidatas.map((f) => f.palabra), ['tirano']);
  });
}
