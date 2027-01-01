import 'dart:convert';
import 'dart:io';

import 'package:cadena_de_palabras/perfil/apodo.dart';
import 'package:cadena_de_palabras/perfil/avatar.dart';
import 'package:cadena_de_palabras/perfil/filtro_apodos.dart';
import 'package:cadena_de_palabras/perfil/terminos.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:motor/motor.dart';

/// RF-02, RF-42 y R-13: apodo, avatar y edad mínima.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final diccionario = DiccionarioCompacto(
    File('assets/diccionario/diccionario.bin').readAsBytesSync(),
  );
  final casos =
      ((jsonDecode(File('test_vectors/apodos.json').readAsStringSync())
                  as Map<String, dynamic>)['casos']
              as List)
          .cast<Map<String, dynamic>>();
  final reglas = File('firestore.rules').readAsStringSync();

  test('pasa los casos que comparte con las reglas de Firestore', () async {
    final filtro = await leerFiltroApodos(rootBundle, diccionario: diccionario);
    for (final caso in casos) {
      final apodo = caso['apodo'] as String;
      expect(filtro.revisar(apodo) == null, caso['app'], reason: '«$apodo»');
    }
    // La app no ofrece nada que las reglas rechacen.
    expect(
      casos.where((c) => c['app'] == true && c['reglas'] != true),
      isEmpty,
    );
  });

  test('sin el diccionario cargado el filtro es más estricto', () async {
    final filtro = await leerFiltroApodos(rootBundle);
    expect(filtro.revisar('Lupita22'), isNull);
    expect(filtro.revisar('elputoamo'), MotivoApodo.noPermitido);
    expect(filtro.revisar('computadora'), MotivoApodo.noPermitido);
  });

  test('dice por qué no se acepta', () {
    final filtro = FiltroApodos(const ['caca']);
    expect(filtro.revisar(''), MotivoApodo.corto);
    expect(filtro.revisar('yo'), MotivoApodo.corto);
    expect(filtro.revisar('a' * 17), MotivoApodo.largo);
    expect(filtro.revisar('año nuevo'), MotivoApodo.caracteres);
    expect(filtro.revisar('CACA_1'), MotivoApodo.noPermitido);
    expect(filtro.revisar('Año_Nuevo'), isNull);
  });

  test('casi ninguna palabra común se rechaza por contener otra', () async {
    final filtro = await leerFiltroApodos(rootBundle, diccionario: diccionario);
    final comunes = ListaComun(
      File('assets/diccionario/comunes.bin').readAsBytesSync(),
    );
    final rechazadas = [
      for (final palabra in comunes.palabras)
        if (palabra.length >= minimoDelApodo &&
            palabra.length <= maximoDelApodo &&
            filtro.revisar(palabra) != null)
          palabra,
    ];
    expect(rechazadas.length, lessThan(10), reason: '$rechazadas');
  });

  test('une la ñ escrita como n más tilde', () {
    expect(limpiarApodo(' Nin\u0303a '), 'Niña');
    expect(claveDelApodo('NIÑA'), 'niña');
  });

  test('las reglas tienen la misma lista, versión y avatares', () {
    expect(reglas, contains("'.*(${raicesProhibidas.join('|')}).*'"));
    expect(reglas, contains("return '$versionTerminos';"));
    expect(reglas, contains('{$minimoDelApodo,$maximoDelApodo}'));
    final avatares = Avatar.values.map((a) => "'${a.name}'").join(', ');
    expect(reglas, contains('avatar in [$avatares]'));
    expect(Avatar.conNombre('gato'), Avatar.gato);
    expect(Avatar.conNombre('otro'), isNull);
    expect(Avatar.conNombre(null), isNull);
  });

  test('la edad mínima se cumple el día del cumpleaños', () {
    final hoy = DateTime(2027, 3, 1, 9);
    bool tiene(int ano, int mes, int dia) =>
        tieneEdadMinima(DateTime(ano, mes, dia), hoy: hoy);
    expect(tiene(2014, 3, 1), isTrue);
    expect(tiene(2014, 3, 2), isFalse);
    expect(tiene(1980, 12, 31), isTrue);
    expect(tiene(2027, 3, 1), isFalse);
  });
}
