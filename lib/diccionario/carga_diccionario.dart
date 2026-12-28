/// Carga del diccionario incluido en la app (RF-25).
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:motor/motor.dart';

const _rutaCompleto = 'assets/diccionario/diccionario.bin'; // no-visible: ruta
const _rutaComunes = 'assets/diccionario/comunes.bin'; // no-visible: ruta

/// Los dos archivos que genera la herramienta de RF-38.
final class Diccionarios {
  /// Para validar palabras y contar letras viables.
  final DiccionarioCompacto completo;

  /// Para el bot y las pistas (JR-15, JR-16).
  final ListaComun comunes;

  /// Lanza [FormatException] si no son del mismo diccionario: la lista común
  /// debe ser un subconjunto exacto del completo (RF-38).
  Diccionarios({required this.completo, required this.comunes}) {
    if (completo.version != comunes.version) {
      throw FormatException('${completo.version} ≠ ${comunes.version}');
    }
  }
}

/// Lee los dos archivos de [paquete]. No copia los bytes: las búsquedas usan el
/// mismo bloque que entrega Flutter (RNF-03).
Future<Diccionarios> leerDiccionarios(AssetBundle paquete) async {
  final (completo, comunes) = await (
    paquete.load(_rutaCompleto),
    paquete.load(_rutaComunes),
  ).wait;
  return Diccionarios(
    completo: DiccionarioCompacto(Uint8List.sublistView(completo)),
    comunes: ListaComun(Uint8List.sublistView(comunes)),
  );
}

/// En qué va la carga.
sealed class EstadoCarga {
  const EstadoCarga();
}

final class CargaEnCurso extends EstadoCarga {
  const CargaEnCurso();
}

final class CargaLista extends EstadoCarga {
  final Diccionarios diccionarios;

  const CargaLista(this.diccionarios);
}

/// Se puede reintentar con [CargaDiccionario.iniciar].
final class CargaFallida extends EstadoCarga {
  const CargaFallida();
}

/// Carga los diccionarios una vez y avisa a la interfaz, que mientras tanto
/// sigue respondiendo (RF-25).
class CargaDiccionario extends ChangeNotifier {
  final Future<Diccionarios> Function() _leer;
  EstadoCarga _estado = const CargaEnCurso();
  bool _leyendo = false;

  CargaDiccionario(this._leer);

  EstadoCarga get estado => _estado;

  /// Empieza la carga, o la reintenta si falló. No hace nada si ya está en
  /// curso o terminada.
  Future<void> iniciar() async {
    if (_leyendo || _estado is CargaLista) return;
    _leyendo = true;
    if (_estado is CargaFallida) _cambiar(const CargaEnCurso());
    try {
      _cambiar(CargaLista(await _leer()));
    } on Object catch (error, pila) {
      // Un archivo ausente lanza un Error y uno dañado, una Exception.
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: pila),
      );
      _cambiar(const CargaFallida());
    } finally {
      _leyendo = false;
    }
  }

  void _cambiar(EstadoCarga estado) {
    _estado = estado;
    notifyListeners();
  }
}
