import 'dart:async';
import 'dart:math';

import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:motor/motor.dart';

import '../cuenta/hoja_cuenta.dart';
import '../cuenta/sesion.dart';
import '../diccionario/carga_diccionario.dart';
import '../l10n/textos.dart';
import '../partida/pantalla_partida.dart';
import '../perfil/filtro_apodos.dart';
import '../perfil/pantalla_registro.dart';
import '../perfil/perfil.dart';

/// Primera pantalla: jugar contra el bot, un amigo o un rival al azar (RF-08).
class PantallaInicio extends StatelessWidget {
  final CargaDiccionario carga;
  final Sesion sesion;
  final Perfiles perfiles;

  const PantallaInicio({
    super.key,
    required this.carga,
    required this.sesion,
    required this.perfiles,
  });

  /// Empieza una partida contra el bot y, si la persona lo pide al terminar,
  /// otra (RF-14).
  Future<void> _jugar(
    NavigatorState navegador,
    Diccionarios diccionarios,
  ) async {
    bool? otraVez;
    do {
      otraVez = await navegador.push<bool>(
        MaterialPageRoute(
          builder: (_) => PantallaPartida(
            diccionario: diccionarios.completo,
            bot: Bot(
              comunes: diccionarios.comunes,
              diccionario: diccionarios.completo,
            ),
            // El sorteo no tiene que coincidir con el servidor: es una partida
            // local (JR-01).
            primerTurno:
                Jugador.values[Random().nextInt(Jugador.values.length)],
          ),
        ),
      );
    } while ((otraVez ?? false) && navegador.mounted);
  }

  /// Las partidas contra otras personas piden iniciar sesión (RF-01), aceptar
  /// los términos (RF-42) y elegir un apodo (RF-02). Todavía no existen: llegan
  /// con RF-06 y RF-13.
  Future<void> _jugarEnLinea(BuildContext context) async {
    if (sesion.estado is! ConSesion) await _mostrarCuenta(context);
    if (!context.mounted) return;
    final estado = sesion.estado;
    if (estado is! ConSesion) return;
    final paquete = DefaultAssetBundle.of(context);
    final listo = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PantallaRegistro(
          sesion: sesion,
          cuenta: estado.cuenta,
          perfiles: perfiles,
          leerFiltro: () => leerFiltroApodos(
            paquete,
            diccionario: switch (carga.estado) {
              CargaLista(:final diccionarios) => diccionarios.completo,
              _ => null,
            },
          ),
        ),
      ),
    );
    if (!(listo ?? false) || !context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) {
        final textos = Textos.of(context);
        return AlertDialog(
          title: Text(textos.proximamente),
          content: Text(textos.proximamenteDetalle),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(textos.entendido),
            ),
          ],
        );
      },
    );
  }

  Future<void> _mostrarCuenta(BuildContext context) =>
      mostrarCuenta(context, sesion: sesion, perfiles: perfiles);

  @override
  Widget build(BuildContext context) {
    final textos = Textos.of(context);
    final estilos = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            onPressed: () => unawaited(_mostrarCuenta(context)),
            tooltip: textos.cuenta,
            icon: const HugeIcon(icon: HugeIcons.strokeRoundedUserCircle),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          // Con letra muy grande el contenido puede no caber (RNF-14).
          child: SingleChildScrollView(
            padding: const .all(24),
            child: Column(
              children: [
                Text(
                  textos.nombreApp,
                  style: estilos.displaySmall,
                  textAlign: .center,
                ),
                const SizedBox(height: 16),
                Text(
                  textos.idiomasDePalabras,
                  style: estilos.bodyLarge,
                  textAlign: .center,
                ),
                const SizedBox(height: 32),
                _AvisoDeCarga(carga),
                // Los tres botones, del ancho del más largo.
                IntrinsicWidth(
                  child: Column(
                    crossAxisAlignment: .stretch,
                    children: [
                      ListenableBuilder(
                        listenable: carga,
                        builder: (context, _) => FilledButton.icon(
                          onPressed: switch (carga.estado) {
                            CargaLista(:final diccionarios) => () => unawaited(
                              _jugar(Navigator.of(context), diccionarios),
                            ),
                            _ => null,
                          },
                          icon: const HugeIcon(
                            icon: HugeIcons.strokeRoundedRobot01,
                          ),
                          label: Text(textos.jugarContraBot),
                        ),
                      ),
                      const SizedBox(height: 8),
                      FilledButton.tonalIcon(
                        onPressed: () => unawaited(_jugarEnLinea(context)),
                        icon: const HugeIcon(
                          icon: HugeIcons.strokeRoundedUserMultiple,
                        ),
                        label: Text(textos.retarAmigo),
                      ),
                      const SizedBox(height: 8),
                      FilledButton.tonalIcon(
                        onPressed: () => unawaited(_jugarEnLinea(context)),
                        icon: const HugeIcon(
                          icon: HugeIcons.strokeRoundedShuffle,
                        ),
                        label: Text(textos.rivalAlAzar),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => showLicensePage(
                    context: context,
                    applicationName: textos.nombreApp,
                  ),
                  child: Text(textos.licencias),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Dice en qué va el diccionario y permite reintentar si falló (RF-25). Cuando
/// está listo no muestra nada.
class _AvisoDeCarga extends StatelessWidget {
  final CargaDiccionario carga;

  const _AvisoDeCarga(this.carga);

  @override
  Widget build(BuildContext context) {
    final textos = Textos.of(context);
    return ListenableBuilder(
      listenable: carga,
      builder: (context, _) {
        final contenido = switch (carga.estado) {
          CargaLista() => const <Widget>[],
          CargaEnCurso() => [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(textos.cargandoDiccionario, textAlign: .center),
            const SizedBox(height: 24),
          ],
          CargaFallida() => [
            Text(textos.errorDiccionario, textAlign: .center),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: carga.iniciar,
              child: Text(textos.reintentar),
            ),
            const SizedBox(height: 24),
          ],
        };
        // TalkBack lee el cambio de estado sin que haya que buscarlo.
        return Semantics(
          liveRegion: true,
          child: Column(mainAxisSize: .min, children: contenido),
        );
      },
    );
  }
}
