/// Registro y verificación de las descargas originales (RF-38, RNF-12).
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

/// Una descarga registrada en `fuentes.json`.
class Fuente {
  /// Nombre corto con que la busca la herramienta.
  final String id;

  /// Archivo o carpeta dentro de `fuentes/`.
  final String ruta;

  /// Suma SHA-256 esperada, calculada con [sumaDe].
  final String sha256;

  /// Las descargas de Google Books Ngram solo las lee `bin/ngram.dart`, que las
  /// resume; `bin/preparar.dart` usa ese resumen.
  bool get esNgram => id.startsWith('ngram_');

  const Fuente({required this.id, required this.ruta, required this.sha256});
}

/// Contenido de `fuentes.json`.
class RegistroDeFuentes {
  /// Versión que se guarda en el diccionario generado (RF-26).
  final int versionDiccionario;

  final List<Fuente> fuentes;

  const RegistroDeFuentes(this.versionDiccionario, this.fuentes);

  factory RegistroDeFuentes.leer(File archivo) {
    final datos = jsonDecode(archivo.readAsStringSync()) as Map<String, dynamic>;
    return RegistroDeFuentes(datos['versionDiccionario'] as int, [
      for (final fuente
          in (datos['fuentes'] as List<dynamic>).cast<Map<String, dynamic>>())
        Fuente(
          id: fuente['id'] as String,
          ruta: fuente['ruta'] as String,
          sha256: fuente['sha256'] as String,
        ),
    ]);
  }
}

/// La suma no coincide con la registrada, o falta la descarga.
class FuenteInvalida implements Exception {
  final String mensaje;

  const FuenteInvalida(this.mensaje);

  @override
  String toString() => mensaje;
}

/// Suma SHA-256 de un archivo o de una carpeta.
///
/// La de una carpeta es la suma de una lista con una línea por cada archivo
/// `.txt`, ordenada por nombre: `<sha256>  <nombre>`. Se ignoran los demás
/// archivos, como los `.DS_Store` que crea macOS.
Future<String> sumaDe(String ruta) async {
  if (FileSystemEntity.isDirectorySync(ruta)) {
    final lineas = StringBuffer();
    for (final archivo in archivosDeTexto(Directory(ruta))) {
      lineas.writeln('${await _sumaDeArchivo(archivo)}  ${nombreDe(archivo)}');
    }
    return sha256.convert(utf8.encode(lineas.toString())).toString();
  }
  final archivo = File(ruta);
  if (!archivo.existsSync()) throw FuenteInvalida('Falta la descarga $ruta');
  return _sumaDeArchivo(archivo);
}

Future<String> _sumaDeArchivo(File archivo) async =>
    (await sha256.bind(archivo.openRead()).first).toString();

/// Los archivos `.txt` de [carpeta], ordenados por nombre.
List<File> archivosDeTexto(Directory carpeta) => carpeta
    .listSync()
    .whereType<File>()
    .where((archivo) => archivo.path.endsWith('.txt'))
    .toList()
  ..sort((a, b) => nombreDe(a).compareTo(nombreDe(b)));

/// El nombre de [archivo], sin la carpeta.
String nombreDe(File archivo) => archivo.uri.pathSegments.last;

/// Comprueba la suma de [fuente] y devuelve su ruta completa.
Future<String> verificar(Fuente fuente, String carpeta) async {
  final ruta = '$carpeta/${fuente.ruta}';
  final suma = await sumaDe(ruta);
  if (suma != fuente.sha256) {
    throw FuenteInvalida('La suma de ${fuente.id} no coincide:\n'
        '  registrada: ${fuente.sha256}\n  calculada:  $suma');
  }
  return ruta;
}
