/// Formato compacto del diccionario y de la lista común (RNF-03, RF-38).
///
/// Las palabras van ordenadas en un solo bloque de bytes y se buscan con
/// búsqueda binaria; nunca se cargan en un `Set<String>`. Los dos archivos
/// comparten esta estructura (enteros de 32 bits sin signo, little-endian):
///
/// | Posición     | Contenido                                               |
/// | ------------ | ------------------------------------------------------- |
/// | 0            | Firma: `CDPD` (diccionario) o `CDPC` (lista común)      |
/// | 4            | Versión del formato ([formatoCompacto])                 |
/// | 8            | Versión del diccionario (RF-26)                         |
/// | 12           | Número de palabras, N                                   |
/// | 16           | N + 1 posiciones: dónde empieza cada palabra            |
/// | 16 + 4(N+1)  | Letras, un byte cada una (Latin-1: a–z y ñ = 0xF1)      |
/// | al final     | Solo en la lista común, N bytes: el rango de frecuencia |
/// |              | de cada palabra (1 a 3)                                 |
///
/// El orden es el de los bytes, así que la ñ va después de la z. Es el mismo en
/// Dart y en TypeScript (RNF-19).
library;

import 'dart:typed_data';

import 'diccionario.dart';
import 'normalizacion.dart';

/// Versión del formato que escriben y leen estas funciones.
const int formatoCompacto = 3;

/// Rangos de frecuencia de la lista común (JR-16). El 1 tiene las palabras más
/// frecuentes.
const int rangosDeFrecuencia = 3;

/// Letras que tiene, como mínimo, una palabra de la lista común: el bot y las
/// pistas no usan palabras más cortas (JR-15, JR-16). Los jugadores sí pueden
/// (JR-04 a, [longitudMinima]).
const int longitudMinimaComun = 3;

const String _firmaDiccionario = 'CDPD';
const String _firmaComunes = 'CDPC';
const int _tamanoCabecera = 16;

/// Diccionario completo, leído del formato compacto.
class DiccionarioCompacto implements Diccionario {
  final _Bloque _bloque;

  /// Lee el diccionario sin copiar [bytes]. Lanza [FormatException] si no
  /// tienen el formato esperado.
  DiccionarioCompacto(Uint8List bytes)
      : _bloque = _Bloque(bytes, _firmaDiccionario, conRangos: false);

  /// Versión del diccionario, que se guarda en cada partida (RF-26).
  int get version => _bloque.version;

  /// Número de palabras.
  int get cantidad => _bloque.cantidad;

  /// Todas las palabras, en el orden del archivo.
  Iterable<String> get palabras => _bloque.palabrasEntre(0, cantidad);

  @override
  bool contiene(String palabra) => _bloque.indiceDe(palabra) != null;

  @override
  int contarPorInicio(String inicio) => _bloque.contarPorInicio(inicio);
}

/// Lista de palabras comunes para el bot y las pistas (JR-15, JR-16), y para saber
/// si un inicio de 2 o 3 letras se puede pedir (JR-07).
class ListaComun implements ConjuntoDePalabras {
  final _Bloque _bloque;

  /// Lee la lista sin copiar [bytes]. Lanza [FormatException] si no tienen el
  /// formato esperado.
  ListaComun(Uint8List bytes)
      : _bloque = _Bloque(bytes, _firmaComunes, conRangos: true);

  /// Versión del diccionario con el que se generó.
  int get version => _bloque.version;

  /// Número de palabras.
  int get cantidad => _bloque.cantidad;

  /// Todas las palabras, en el orden del archivo.
  Iterable<String> get palabras => _bloque.palabrasEntre(0, cantidad);

  @override
  bool contiene(String palabra) => _bloque.indiceDe(palabra) != null;

  @override
  int contarPorInicio(String inicio) => _bloque.contarPorInicio(inicio);

  /// El rango de frecuencia de [palabra], de 1 a [rangosDeFrecuencia], o `null`
  /// si no está en la lista.
  int? rangoDe(String palabra) {
    final indice = _bloque.indiceDe(palabra);
    return indice == null ? null : _bloque.rango(indice);
  }

  /// Las palabras que empiezan con [inicio] y tienen ese [rango].
  Iterable<String> palabrasCon(String inicio, {required int rango}) sync* {
    final (desde, hasta) = _bloque.rangoDeInicio(inicio);
    for (var i = desde; i < hasta; i++) {
      if (_bloque.rango(i) == rango) yield _bloque.palabra(i);
    }
  }
}

/// Escribe el diccionario completo. Lanza [ArgumentError] si una palabra
/// incumple lo que promete [Diccionario].
Uint8List codificarDiccionario(Iterable<String> palabras,
        {required int version}) =>
    _codificar(_firmaDiccionario, palabras.toSet(), version,
        minimo: longitudMinima);

/// Escribe la lista común a partir del rango de cada palabra. Lanza
/// [ArgumentError] si un rango no está entre 1 y [rangosDeFrecuencia], o si una
/// palabra no está normalizada o tiene menos de [longitudMinimaComun] letras.
Uint8List codificarListaComun(Map<String, int> rangos, {required int version}) {
  for (final MapEntry(key: palabra, value: rango) in rangos.entries) {
    if (rango < 1 || rango > rangosDeFrecuencia) {
      throw ArgumentError.value(rango, palabra, 'rango inválido');
    }
  }
  return _codificar(_firmaComunes, rangos.keys, version,
      minimo: longitudMinimaComun, rangos: rangos);
}

Uint8List _codificar(String firma, Iterable<String> sinOrden, int version,
    {required int minimo, Map<String, int>? rangos}) {
  final palabras = sinOrden.toList()..sort();
  var letras = 0;
  for (final palabra in palabras) {
    if (normalizar(palabra) != palabra || palabra.length < minimo) {
      throw ArgumentError.value(palabra, 'palabras', 'no cabe en el archivo');
    }
    letras += palabra.length;
  }

  final inicioLetras = _tamanoCabecera + 4 * (palabras.length + 1);
  final bytes = Uint8List(
      inicioLetras + letras + (rangos == null ? 0 : palabras.length));
  final datos = ByteData.sublistView(bytes);
  bytes.setAll(0, firma.codeUnits);
  datos.setUint32(4, formatoCompacto, Endian.little);
  datos.setUint32(8, version, Endian.little);
  datos.setUint32(12, palabras.length, Endian.little);

  var posicion = 0;
  for (var i = 0; i < palabras.length; i++) {
    datos.setUint32(_tamanoCabecera + 4 * i, posicion, Endian.little);
    bytes.setAll(inicioLetras + posicion, palabras[i].codeUnits);
    posicion += palabras[i].length;
    if (rangos != null) {
      bytes[inicioLetras + letras + i] = rangos[palabras[i]]!;
    }
  }
  datos.setUint32(
      _tamanoCabecera + 4 * palabras.length, posicion, Endian.little);
  return bytes;
}

/// Lectura y búsqueda sobre la estructura común a los dos archivos.
class _Bloque {
  final Uint8List _bytes;
  final ByteData _datos;
  final int version;
  final int cantidad;
  final int _inicioLetras;
  final int _finLetras;

  _Bloque._(this._bytes, this._datos, this.version, this.cantidad,
      this._inicioLetras, this._finLetras);

  factory _Bloque(Uint8List bytes, String firma, {required bool conRangos}) {
    if (bytes.length < _tamanoCabecera + 4 ||
        String.fromCharCodes(bytes, 0, 4) != firma) {
      throw FormatException('No es un archivo $firma');
    }
    final datos = ByteData.sublistView(bytes);
    final formato = datos.getUint32(4, Endian.little);
    if (formato != formatoCompacto) {
      throw FormatException('Versión de formato desconocida: $formato');
    }
    final cantidad = datos.getUint32(12, Endian.little);
    final inicioLetras = _tamanoCabecera + 4 * (cantidad + 1);
    if (inicioLetras > bytes.length) {
      throw const FormatException('El archivo está incompleto');
    }
    final finLetras = inicioLetras +
        datos.getUint32(_tamanoCabecera + 4 * cantidad, Endian.little);
    if (finLetras + (conRangos ? cantidad : 0) != bytes.length) {
      throw const FormatException('El tamaño del archivo no coincide');
    }
    return _Bloque._(bytes, datos, datos.getUint32(8, Endian.little), cantidad,
        inicioLetras, finLetras);
  }

  int _posicion(int indice) =>
      _inicioLetras +
      _datos.getUint32(_tamanoCabecera + 4 * indice, Endian.little);

  String palabra(int indice) => String.fromCharCodes(
      _bytes, _posicion(indice), _posicion(indice + 1));

  Iterable<String> palabrasEntre(int desde, int hasta) sync* {
    for (var i = desde; i < hasta; i++) {
      yield palabra(i);
    }
  }

  /// Solo existe en la lista común.
  int rango(int indice) => _bytes[_finLetras + indice];

  int? indiceDe(String buscada) {
    final codigos = buscada.codeUnits;
    final indice = _primeraDesde(codigos);
    return indice < cantidad && _comparar(indice, codigos) == 0 ? indice : null;
  }

  /// Primera palabra que empieza con [inicio] y primera que ya no: dos
  /// búsquedas binarias (JR-07).
  (int, int) rangoDeInicio(String inicio) {
    if (inicio.isEmpty) {
      throw ArgumentError.value(inicio, 'inicio', 'está vacío');
    }
    final codigos = inicio.codeUnits;
    final siguiente = [...codigos]..last += 1;
    return (_primeraDesde(codigos), _primeraDesde(siguiente));
  }

  int contarPorInicio(String inicio) {
    final (desde, hasta) = rangoDeInicio(inicio);
    return hasta - desde;
  }

  /// Búsqueda binaria: índice de la primera palabra mayor o igual a [codigos].
  int _primeraDesde(List<int> codigos) {
    var bajo = 0;
    var alto = cantidad;
    while (bajo < alto) {
      final medio = (bajo + alto) >> 1;
      if (_comparar(medio, codigos) < 0) {
        bajo = medio + 1;
      } else {
        alto = medio;
      }
    }
    return bajo;
  }

  int _comparar(int indice, List<int> codigos) {
    final inicio = _posicion(indice);
    final largo = _posicion(indice + 1) - inicio;
    for (var i = 0; i < largo && i < codigos.length; i++) {
      final diferencia = _bytes[inicio + i] - codigos[i];
      if (diferencia != 0) return diferencia;
    }
    return largo - codigos.length;
  }
}
