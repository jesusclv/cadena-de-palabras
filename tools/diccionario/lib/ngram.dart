/// Lectura de Google Books Ngram v3 (RF-38).
library;

import 'dart:convert';

import 'package:motor/motor.dart';

/// Primer año que se cuenta. La colección llega hasta 2019; son los mismos
/// años que usa la lista de frecuencia en inglés, de `orgtre`.
const int primerAno = 2010;

/// Apariciones de una palabra en los libros, sin distinguir acentos.
class Conteo {
  /// Escrita toda en minúsculas.
  int minusculas = 0;

  /// Con alguna mayúscula: nombres propios, siglas e inicios de oración.
  int mayusculas = 0;

  /// La forma en minúsculas más usada, con sus acentos.
  String forma = '';
  int _deLaForma = 0;

  /// Suma lo que otra parte de la colección contó de la misma palabra.
  void unir(Conteo otro) {
    minusculas += otro.minusculas;
    mayusculas += otro.mayusculas;
    if (otro._deLaForma > _deLaForma) {
      _deLaForma = otro._deLaForma;
      forma = otro.forma;
    }
  }

  void agregar(String original, int veces) {
    if (original != original.toLowerCase()) {
      mayusculas += veces;
      return;
    }
    minusculas += veces;
    if (veces > _deLaForma) {
      _deLaForma = veces;
      forma = original;
    }
  }
}

const _tab = 9, _salto = 10, _coma = 44, _guionBajo = 95;

/// Suma en [conteos] las líneas `palabra TAB año,veces,libros TAB …` de [datos]
/// desde [primerAno]. Descarta las que llevan etiqueta gramatical (`casa_NOUN`)
/// y las que no pueden estar en la lista común, porque son muy cortas o tienen
/// otros caracteres (JR-16, JR-04 b).
Future<void> leerNgram(
    Stream<List<int>> datos, Map<String, Conteo> conteos) async {
  final palabra = <int>[];
  var enPalabra = true, valida = true;
  var campo = 0, ano = 0, veces = 0, total = 0;

  void cerrarAno() {
    if (ano >= primerAno) total += veces;
    campo = ano = veces = 0;
  }

  void cerrarLinea() {
    if (!enPalabra && valida) {
      cerrarAno();
      if (total > 0) {
        final original = utf8.decode(palabra, allowMalformed: true);
        final normal = normalizar(original);
        if (normal != null && normal.length >= longitudMinimaComun) {
          (conteos[normal] ??= Conteo()).agregar(original, total);
        }
      }
    }
    palabra.clear();
    enPalabra = valida = true;
    campo = ano = veces = total = 0;
  }

  await for (final bloque in datos) {
    for (var i = 0; i < bloque.length; i++) {
      final byte = bloque[i];
      if (byte == _salto) {
        cerrarLinea();
      } else if (!valida) {
        continue;
      } else if (enPalabra) {
        if (byte == _tab) {
          enPalabra = false;
        } else if (byte == _guionBajo || byte < 65) {
          valida = false; // etiqueta, cifra o signo
        } else {
          palabra.add(byte);
        }
      } else if (byte == _tab) {
        cerrarAno();
      } else if (byte == _coma) {
        campo++;
      } else if (campo == 0) {
        ano = ano * 10 + byte - 48;
      } else if (campo == 1) {
        veces = veces * 10 + byte - 48;
      }
    }
  }
  cerrarLinea();
}

/// Una línea del resumen: palabra normalizada, forma más usada y conteos.
class Frecuencia {
  final String palabra;
  final String forma;
  final int minusculas;
  final int mayusculas;

  const Frecuencia(this.palabra, this.forma, this.minusculas, this.mayusculas);
}

/// Escribe el resumen de [conteos], de la palabra más frecuente a la menos.
/// Omite las que aparecen menos de [minimo] veces.
String escribirResumen(Map<String, Conteo> conteos, {required int minimo}) {
  final entradas = conteos.entries
      .where((e) => e.value.minusculas >= minimo)
      .toList()
    ..sort((a, b) {
      final orden = b.value.minusculas.compareTo(a.value.minusculas);
      return orden != 0 ? orden : a.key.compareTo(b.key);
    });
  final texto = StringBuffer();
  for (final MapEntry(key: palabra, value: c) in entradas) {
    texto.writeln('$palabra\t${c.forma}\t${c.minusculas}\t${c.mayusculas}');
  }
  return texto.toString();
}

/// Lee lo que escribió [escribirResumen], en el mismo orden.
List<Frecuencia> leerResumen(String contenido) => [
      for (final linea in const LineSplitter().convert(contenido))
        if (linea.split('\t') case [final p, final f, final min, final may])
          Frecuencia(p, f, int.parse(min), int.parse(may))
        else
          throw FormatException('Línea inválida en el resumen', linea),
    ];
