/// Unión, filtros y rangos: de las fuentes a los dos archivos de RF-38.
library;

import 'dart:convert';

import 'package:motor/motor.dart';

import 'ngram.dart';

/// Reúne palabras ya normalizadas y cuenta de dónde salieron.
class Union {
  final Set<String> palabras = {};

  /// Las únicas palabras de menos de [longitudMinimaComun] letras que se
  /// admiten: en las fuentes, casi todas las demás son abreviaturas o letras
  /// sueltas (JR-04 a, `propias/cortas.txt`).
  final Set<String> cortas;

  Union({this.cortas = const {}});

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
    } else if (palabra.length < longitudMinimaComun &&
        !cortas.contains(palabra)) {
      _rechazar(fuente, 'corta sin revisar');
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
/// tamaño (JR-16). Solo quedan palabras del [diccionario] de al menos
/// [longitudMinimaComun] letras que no estén en [excluidas].
Comunes clasificar(Iterable<String> frecuencias,
    {required Set<String> diccionario, required Set<String> excluidas}) {
  final validas = <String>{};
  final faltantes = <String>{};
  for (final entrada in frecuencias) {
    final palabra = normalizar(entrada);
    if (palabra == null ||
        palabra.length < longitudMinimaComun ||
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

/// Palabras que debe tener, como mínimo, cada letra de la lista común.
///
/// El bot no usa otras (JR-16). Con menos, un jugador que siempre le deje la
/// misma letra lo deja sin palabras y le gana casi siempre. Con 60 ya no saca
/// ventaja: se comprueba con `bin/simular_bot.dart truco`.
const int minimoDeComunes = 60;

/// Las letras de la lista común con menos de [minimoDeComunes] palabras y
/// cuántas tienen. Omite las letras en las que no termina ninguna palabra del
/// [diccionario], como la ñ: nadie puede dejárselas al bot una y otra vez.
Map<String, int> letrasEscasas(Iterable<String> comunes,
    {required Iterable<String> diccionario}) {
  final cantidad = <String, int>{};
  for (final palabra in comunes) {
    cantidad.update(palabra[0], (n) => n + 1, ifAbsent: () => 1);
  }
  final finales = {for (final p in diccionario) p[p.length - 1]};
  return {
    for (final letra in alfabeto)
      if (finales.contains(letra) && (cantidad[letra] ?? 0) < minimoDeComunes)
        letra: cantidad[letra] ?? 0,
  };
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

/// Casos compartidos entre Dart y TypeScript para leer el diccionario (RNF-19).
///
/// Salen de [palabras], antes de codificar, así que sirven para comprobar a los
/// dos lectores. Incluye las palabras [probadas], estén o no en el
/// diccionario, y la primera, la del medio y la última de cada letra.
String vectoresDelDiccionario(Set<String> palabras,
    {required int version, required Iterable<String> probadas}) {
  final porLetra = {for (final letra in alfabeto) letra: <String>[]};
  for (final palabra in palabras.toList()..sort()) {
    porLetra[palabra[0]]!.add(palabra);
  }
  final casos = {
    ...probadas,
    for (final lista in porLetra.values)
      if (lista.isNotEmpty) ...[lista.first, lista[lista.length ~/ 2], lista.last],
  };
  // Las 27 letras y las 2 y 3 primeras letras de cada caso (JR-07).
  final inicios = {
    ...alfabeto,
    for (final caso in casos)
      if (normalizar(caso) == caso)
        for (var n = 2; n <= 3 && n <= caso.length; n++) caso.substring(0, n),
  };
  return '${const JsonEncoder.withIndent('  ').convert({
        'nota': 'Generado por tools/diccionario/bin/preparar.dart. '
            'No se edita a mano.',
        'version': version,
        'cantidad': palabras.length,
        'porInicio': {
          for (final inicio in inicios)
            inicio: porLetra[inicio[0]]!
                .where((palabra) => palabra.startsWith(inicio))
                .length,
        },
        'palabras': {
          for (final palabra in casos) palabra: palabras.contains(palabra),
        },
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
