import 'package:motor/motor.dart';
import 'package:test/test.dart';

import 'apoyo/diccionario_en_memoria.dart';

/// El diccionario falso cumple el contrato de [Diccionario].
void main() {
  test('JR-05: une los idiomas sin contar dos veces la misma palabra', () {
    final diccionario = DiccionarioEnMemoria(['animal', 'árbol', 'animal', 'apple']);
    expect(diccionario.contarPorInicial('a'), 3);
  });

  test('JR-03: guarda las palabras normalizadas y conserva la ñ', () {
    final diccionario = DiccionarioEnMemoria(['Ñandú', 'nube']);
    expect(diccionario.contiene('ñandu'), isTrue);
    expect(diccionario.contiene('Ñandú'), isFalse);
    expect(diccionario.contarPorInicial('ñ'), 1);
    expect(diccionario.contarPorInicial('n'), 1);
  });

  test('JR-04 a: no admite palabras de menos de longitudMinima letras', () {
    expect(() => DiccionarioEnMemoria(['a' * (longitudMinima - 1)]), throwsArgumentError);
    expect(DiccionarioEnMemoria(['a' * longitudMinima]).contarPorInicial('a'), 1);
  });
}
