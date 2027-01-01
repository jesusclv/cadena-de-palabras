import 'package:material_ui/material_ui.dart';

import '../l10n/textos.dart';
import '../perfil/avatar.dart';
import '../perfil/perfil.dart';
import 'boton_google.dart';
import 'sesion.dart';

/// Pide iniciar sesión, o muestra la cuenta si ya hay una (RF-01, RF-03). Se
/// cierra sola al entrar.
Future<void> mostrarCuenta(
  BuildContext context, {
  required Sesion sesion,
  required Perfiles perfiles,
}) => showModalBottomSheet<void>(
  context: context,
  useSafeArea: true,
  // Con letra muy grande necesita más de media pantalla (RNF-14).
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => HojaCuenta(sesion, perfiles),
);

class HojaCuenta extends StatefulWidget {
  final Sesion sesion;
  final Perfiles perfiles;

  const HojaCuenta(this.sesion, this.perfiles, {super.key});

  @override
  State<HojaCuenta> createState() => _HojaCuentaState();
}

class _HojaCuentaState extends State<HojaCuenta> {
  bool _fallo = false;

  Future<void> _entrar() async {
    setState(() => _fallo = false);
    final resultado = await widget.sesion.entrarConGoogle();
    if (!mounted) return;
    if (resultado == .entro) return Navigator.of(context).pop();
    setState(() => _fallo = resultado == .fallo);
  }

  Future<void> _salir() async {
    setState(() => _fallo = false);
    final pudo = await widget.sesion.salir();
    if (!mounted) return;
    if (pudo) return Navigator.of(context).pop();
    setState(() => _fallo = true);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.sesion,
    builder: (context, _) {
      final textos = Textos.of(context);
      final tema = Theme.of(context);
      final estado = widget.sesion.estado;
      final ocupada = widget.sesion.ocupada;
      return SingleChildScrollView(
        padding: const .fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: .min,
          crossAxisAlignment: .stretch,
          children: [
            Text(
              estado is ConSesion ? textos.tuCuenta : textos.entraParaJugar,
              style: tema.textTheme.titleLarge,
              textAlign: .center,
            ),
            const SizedBox(height: 8),
            if (estado case ConSesion(:final cuenta))
              _MiPerfil(cuenta.id, widget.perfiles, key: ValueKey(cuenta.id)),
            Text(switch (estado) {
              ConSesion(:final cuenta) => cuenta.correo ?? textos.conGoogle,
              SesionNoDisponible() => textos.sesionNoDisponible,
              _ when widget.sesion.esperaPorEdad => textos.esperaPorEdad,
              _ => textos.leoSinCuenta,
            }, textAlign: .center),
            const SizedBox(height: 24),
            if (_fallo) ...[
              Semantics(
                liveRegion: true,
                child: Text(
                  textos.errorSesion,
                  style: TextStyle(color: tema.colorScheme.error),
                  textAlign: .center,
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (ocupada || estado is SesionPorSaber)
              const Center(child: CircularProgressIndicator())
            else ...[
              if (estado is SinSesion && !widget.sesion.esperaPorEdad) ...[
                BotonGoogle(onPressed: _entrar),
                const SizedBox(height: 16),
                Text(
                  textos.privacidadGoogle,
                  style: tema.textTheme.bodySmall,
                  textAlign: .center,
                ),
                const SizedBox(height: 8),
              ],
              if (estado is ConSesion)
                OutlinedButton(
                  onPressed: _salir,
                  child: Text(textos.cerrarSesion),
                ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(
                  estado is SinSesion ? textos.ahoraNo : textos.cerrar,
                ),
              ),
            ],
          ],
        ),
      );
    },
  );
}

/// El apodo y el avatar del jugador (RF-02). No muestra nada si todavía no los
/// elige o no hay conexión.
class _MiPerfil extends StatefulWidget {
  final String uid;
  final Perfiles perfiles;

  const _MiPerfil(this.uid, this.perfiles, {super.key});

  @override
  State<_MiPerfil> createState() => _MiPerfilState();
}

class _MiPerfilState extends State<_MiPerfil> {
  late final _perfil = widget.perfiles.leer(widget.uid);

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _perfil,
    builder: (context, resultado) => switch (resultado.data) {
      null => const SizedBox.shrink(),
      final perfil => Padding(
        padding: const .only(bottom: 8),
        child: Column(
          children: [
            DibujoAvatar(perfil.avatar),
            const SizedBox(height: 8),
            Text(
              perfil.apodo,
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: .center,
            ),
          ],
        ),
      ),
    },
  );
}
