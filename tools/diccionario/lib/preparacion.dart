/// Unión, filtros y rangos: de las fuentes a los dos archivos de RF-38.
library;

import 'dart:convert';
import 'dart:math';

import 'package:motor/motor.dart';

import 'ngram.dart';

/// Reúne palabras ya normalizadas y cuenta de dónde salieron.
class Union {
  final Set<String> palabras = {};

  /// Palabras nuevas que aportó cada fuente.
  final Map<String, int> aportes = {};

  /// Rechazos por fuente y motivo.
  final Map<String, Map<String, int>> rechazos = {};

  /// Normaliza y agrega las entradas de [fuente]. Descarta las que no podrían
  /// jugarse por JR-04 a y b.
  void agregar(String fuente, Iterable<String> entradas) {
    for (final entrada in entradas) {
      agregarUna(fuente, entrada);
    }
  }

  /// Igual que [agregar], con una sola entrada.
  void agregarUna(String fuente, String entrada) {
    aportes.putIfAbsent(fuente, () => 0);
    final palabra = normalizar(entrada);
    if (palabra == null) {
      _rechazar(fuente, 'caracteres inválidos');
    } else if (palabra.length < longitudMinima) {
      _rechazar(fuente, 'muy corta');
    } else if (palabras.add(palabra)) {
      aportes[fuente] = aportes[fuente]! + 1;
    }
  }

  /// Quita las palabras de [exclusiones] y devuelve las que estaban.
  Set<String> excluir(Iterable<String> exclusiones) => {
        for (final palabra in normalizarLista(exclusiones))
          if (palabras.remove(palabra)) palabra,
      };

  void _rechazar(String fuente, String motivo) => rechazos
      .putIfAbsent(fuente, () => {})
      .update(motivo, (n) => n + 1, ifAbsent: () => 1);
}

/// Normaliza una lista escrita a mano. A diferencia de las fuentes, un error
/// aquí se corrige en la lista: lanza [FormatException].
Set<String> normalizarLista(Iterable<String> entradas) => {
      for (final entrada in entradas)
        switch (normalizar(entrada)) {
          final String palabra when palabra.length >= longitudMinima => palabra,
          _ => throw FormatException('No se puede jugar por JR-04', entrada),
        },
    };

/// Los nombres que reúnen al menos [minimo] personas, sumando las fuentes.
///
/// Suma después de normalizar, para que *Xóchitl* y *XOCHITL* cuenten juntos.
Set<String> nombresFrecuentes(Iterable<Map<String, int>> fuentes,
    {required int minimo}) {
  final personas = <String, int>{};
  for (final fuente in fuentes) {
    for (final MapEntry(key: nombre, value: cantidad) in fuente.entries) {
      final normalizado = normalizar(nombre);
      if (normalizado == null) continue;
      personas.update(normalizado, (n) => n + cantidad,
          ifAbsent: () => cantidad);
    }
  }
  return {
    for (final MapEntry(key: nombre, value: cantidad) in personas.entries)
      if (cantidad >= minimo) nombre,
  };
}

/// Resultado de cruzar una lista de frecuencia con el diccionario.
class Comunes {
  /// Rango de frecuencia de cada palabra, de 1 a [rangosDeFrecuencia].
  final Map<String, int> rangos;

  /// Palabras frecuentes que no están en el diccionario, por frecuencia.
  final List<String> faltantes;

  const Comunes(this.rangos, this.faltantes);
}

/// Divide [frecuencias], de la más frecuente a la menos, en rangos del mismo
/// tamaño (JR-16). Solo quedan palabras del [diccionario] que no estén en
/// [excluidas].
Comunes clasificar(Iterable<String> frecuencias,
    {required Set<String> diccionario, required Set<String> excluidas}) {
  final validas = <String>{};
  final faltantes = <String>{};
  for (final entrada in frecuencias) {
    final palabra = normalizar(entrada);
    if (palabra == null ||
        palabra.length < longitudMinima ||
        excluidas.contains(palabra)) {
      continue;
    }
    (diccionario.contains(palabra) ? validas : faltantes).add(palabra);
  }
  var posicion = 0;
  return Comunes({
    for (final palabra in validas)
      palabra: posicion++ * rangosDeFrecuencia ~/ validas.length + 1,
  }, faltantes.toList());
}

/// El femenino y los plurales de cada participio masculino de [participios]:
/// de *roto*, *rota*, *rotos* y *rotas*. Omite los que no terminan en o, que
/// ya son femeninos o plurales.
Set<String> completarParticipios(Iterable<String> participios) => {
      for (final participio in participios)
        if (participio.endsWith('o'))
          for (final fin in ['a', 'os', 'as'])
            '${participio.substring(0, participio.length - 1)}$fin',
    };

/// Los infinitivos con -se de los verbos de [palabras], *quejarse* de *quejar*,
/// que aparecen al menos [minimo] veces en [resumen] (sección 3.3).
///
/// El resumen solo elige entre verbos ya aceptados: no agrega ninguno. Para no
/// tomar por verbos *mar* o *zar*, también debe estar el imperfecto: *quejaba*.
Set<String> infinitivosConSe(Iterable<Frecuencia> resumen,
        {required Set<String> palabras, required int minimo}) =>
    {
      for (final f in resumen)
        if (f.minusculas >= minimo &&
            RegExp(r'[aei]rse$').hasMatch(f.palabra) &&
            palabras.contains(_sinSe(f.palabra)) &&
            _imperfectos(_sinSe(f.palabra)).any(palabras.contains))
          f.palabra,
    };

String _sinSe(String infinitivo) =>
    infinitivo.substring(0, infinitivo.length - 2);

/// Los imperfectos posibles de [infinitivo]. Solo tres verbos lo tienen
/// irregular: *ver* y sus derivados conservan la e (*veía*, *preveía*), y *ser*
/// e *ir* quedan fuera de la regla. *Irse* va en la lista propia.
List<String> _imperfectos(String infinitivo) {
  final raiz = infinitivo.substring(0, infinitivo.length - 2);
  return infinitivo.endsWith('ar')
      ? ['${raiz}aba']
      : ['${raiz}ia', if (infinitivo.endsWith('ver')) '${raiz}eia'];
}

/// Las [palabras] más el infinitivo con -se de las que terminan en r, para
/// que *suicidarse* tenga el mismo trato que *suicidar*.
Set<String> conInfinitivosEnSe(Set<String> palabras) => {
      ...palabras,
      for (final palabra in palabras)
        if (palabra.endsWith('r')) '${palabra}se',
    };

/// El nivel de frecuencia de cada palabra del [diccionario] para el respaldo
/// del bot y las pistas (JR-15, JR-16).
///
/// La escala es logarítmica: entre un nivel y el siguiente, las [apariciones]
/// crecen alrededor de un 8 %. Las [reservadas] nunca se eligen.
Map<String, int> nivelesDeFrecuencia(Set<String> diccionario,
    {required Map<String, int> apariciones, required Set<String> reservadas}) {
  final tope = log(1 +
      diccionario.fold(0, (mayor, p) => max(mayor, apariciones[p] ?? 0)));
  return {
    for (final palabra in diccionario)
      palabra: switch (apariciones[palabra]) {
        _ when reservadas.contains(palabra) => nivelReservado,
        final int n when n > 0 => nivelMinimo +
            (log(1 + n) / tope * (nivelMaximo - nivelMinimo)).round(),
        _ => nivelMinimo,
      },
  };
}

/// Casos compartidos entre Dart y TypeScript para leer el diccionario (RNF-19).
///
/// Salen de [niveles], antes de codificar, así que sirven para comprobar a los
/// dos lectores. Incluye las palabras [probadas], estén o no en el
/// diccionario, y la primera, la del medio y la última de cada letra.
String vectoresDelDiccionario(Map<String, int> niveles,
    {required int version, required Iterable<String> probadas}) {
  final porLetra = {for (final letra in alfabeto) letra: <String>[]};
  for (final palabra in niveles.keys.toList()..sort()) {
    porLetra[palabra[0]]!.add(palabra);
  }
  final casos = {
    ...probadas,
    for (final lista in porLetra.values)
      if (lista.isNotEmpty) ...[lista.first, lista[lista.length ~/ 2], lista.last],
  };
  return '${const JsonEncoder.withIndent('  ').convert({
        'nota': 'Generado por tools/diccionario/bin/preparar.dart. '
            'No se edita a mano.',
        'version': version,
        'cantidad': niveles.length,
        'porInicial': {
          for (final MapEntry(key: letra, value: lista) in porLetra.entries)
            letra: lista.length,
        },
        'palabras': {for (final palabra in casos) palabra: niveles[palabra]},
      })}\n';
}

/// Une los rangos de los dos idiomas. Si una palabra está en ambos, queda el
/// más frecuente (JR-05).
Map<String, int> unirRangos(Iterable<Map<String, int>> idiomas) {
  final union = <String, int>{};
  for (final rangos in idiomas) {
    for (final MapEntry(key: palabra, value: rango) in rangos.entries) {
      union.update(palabra, (r) => r < rango ? r : rango, ifAbsent: () => rango);
    }
  }
  return union;
}
