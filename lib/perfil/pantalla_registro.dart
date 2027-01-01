import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart';

import '../cuenta/sesion.dart';
import '../l10n/textos.dart';
import 'apodo.dart';
import 'avatar.dart';
import 'perfil.dart';
import 'terminos.dart';

/// En qué parte del registro va el jugador.
enum _Paso { cargando, sinConexion, edad, sinEdad, terminos, perfil }

/// Lo que falta para jugar en línea con una cuenta nueva: la edad, los términos
/// (RF-42) y el apodo con su avatar (RF-02). Si no falta nada, se cierra sola.
///
/// Se cierra con `true` cuando la cuenta ya puede jugar en línea. Si se deja a la
/// mitad, la próxima vez sigue en lo que falta.
class PantallaRegistro extends StatefulWidget {
  final Sesion sesion;
  final Cuenta cuenta;
  final Perfiles perfiles;

  final Future<FiltroApodos> Function() leerFiltro;

  const PantallaRegistro({
    super.key,
    required this.sesion,
    required this.cuenta,
    required this.perfiles,
    required this.leerFiltro,
  });

  @override
  State<PantallaRegistro> createState() => _PantallaRegistroState();
}

class _PantallaRegistroState extends State<PantallaRegistro> {
  final _apodo = TextEditingController();
  late FiltroApodos _filtro;
  _Paso _paso = .cargando;
  Avatar _avatar = .gato;
  bool _conPerfil = false;
  bool _ocupado = false;
  String? _errorApodo;
  String? _aviso;

  String get _uid => widget.cuenta.id;

  @override
  void initState() {
    super.initState();
    unawaited(_cargar());
  }

  @override
  void dispose() {
    _apodo.dispose();
    super.dispose();
  }

  Future<void> _cargar() async {
    setState(() => _paso = .cargando);
    try {
      final (perfil, acepto, filtro) = await (
        widget.perfiles.leer(_uid),
        widget.perfiles.aceptoTerminos(_uid),
        widget.leerFiltro(),
      ).wait;
      if (!mounted) return;
      _filtro = filtro;
      if (perfil != null && acepto) return Navigator.of(context).pop(true);
      _conPerfil = perfil != null;
      if (!acepto && !_conPerfil && widget.sesion.esperaPorEdad) {
        if (!await widget.sesion.descartarCuentaNueva()) {
          throw StateError('no se borró la cuenta'); // no-visible: registro
        }
        if (mounted) setState(() => _paso = .sinEdad);
        return;
      }
      // La edad solo se pregunta a las cuentas nuevas.
      setState(
        () => _paso = acepto ? .perfil : (_conPerfil ? .terminos : .edad),
      );
    } on Object catch (error) {
      debugPrint('$error');
      if (mounted) setState(() => _paso = .sinConexion);
    }
  }

  /// Hace [tarea] sin permitir otra a la vez y avisa si falla.
  Future<void> _intentar(Future<void> Function() tarea) async {
    if (_ocupado) return;
    final textos = Textos.of(context);
    setState(() {
      _ocupado = true;
      _aviso = null;
    });
    try {
      await tarea();
    } on Object catch (error) {
      debugPrint('$error');
      _aviso = textos.errorPerfil;
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _elegirFecha() async {
    final hoy = clock.now();
    // Sin una fecha inicial ni pistas de la edad que hace falta.
    final nacimiento = await showDatePicker(
      context: context,
      firstDate: DateTime(hoy.year - 120),
      lastDate: hoy,
      initialDatePickerMode: .year,
      helpText: Textos.of(context).fechaNacimientoTitulo,
    );
    if (nacimiento == null || !mounted) return;
    if (tieneEdadMinima(nacimiento, hoy: hoy)) {
      return setState(() => _paso = .terminos);
    }
    // Al cargar de nuevo se borra la cuenta. Si falla, solo puede reintentar eso,
    // no elegir otra fecha.
    await widget.sesion.recordarSinEdad();
    if (mounted) await _cargar();
  }

  Future<void> _aceptar() => _intentar(() async {
    await widget.perfiles.aceptarTerminos(_uid);
    if (!mounted) return;
    if (_conPerfil) return Navigator.of(context).pop(true);
    _paso = .perfil;
  });

  Future<void> _abrir(PaginaLegal pagina) async {
    final textos = Textos.of(context);
    final mensajes = ScaffoldMessenger.of(context);
    final idioma = Localizations.localeOf(context).languageCode;
    bool pudo;
    try {
      pudo = await widget.perfiles.abrir(pagina, idioma: idioma);
    } on PlatformException catch (error) {
      debugPrint('$error');
      pudo = false;
    }
    if (!pudo) {
      mensajes.showSnackBar(SnackBar(content: Text(textos.errorPagina)));
    }
  }

  Future<void> _guardar() async {
    final textos = Textos.of(context);
    final apodo = limpiarApodo(_apodo.text);
    final error = switch (_filtro.revisar(apodo)) {
      null => null,
      .corto => textos.apodoCorto(minimoDelApodo),
      .largo => textos.apodoLargo(maximoDelApodo),
      .caracteres => textos.apodoCaracteres,
      .noPermitido => textos.apodoNoPermitido,
    };
    setState(() => _errorApodo = error);
    if (error != null) return;
    var libre = false;
    await _intentar(() async {
      libre = await widget.perfiles.apodoLibre(apodo);
      if (!libre) _errorApodo = textos.apodoOcupado;
    });
    if (!libre || !mounted || !await _confirmar(apodo)) return;
    await _intentar(() async {
      try {
        await widget.perfiles.crear(
          _uid,
          Perfil(apodo: apodo, avatar: _avatar),
        );
        if (mounted) Navigator.of(context).pop(true);
      } on ApodoOcupado {
        _errorApodo = textos.apodoOcupado;
      }
    });
  }

  Future<bool> _confirmar(String apodo) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) {
          final textos = Textos.of(context);
          return AlertDialog(
            icon: DibujoAvatar(_avatar),
            title: Text(textos.confirmarPerfilTitulo(apodo)),
            content: Text(textos.confirmarPerfilDetalle),
            scrollable: true,
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(textos.cambiarPerfil),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(textos.guardarPerfil),
              ),
            ],
          );
        },
      ) ??
      false;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: SafeArea(
      child: Center(
        // Con letra muy grande el contenido puede no caber (RNF-14).
        child: SingleChildScrollView(
          padding: const .fromLTRB(24, 0, 24, 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              mainAxisSize: .min,
              crossAxisAlignment: .stretch,
              children: [
                ..._contenido(context),
                if (_aviso case final aviso?) ...[
                  const SizedBox(height: 16),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      aviso,
                      textAlign: .center,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );

  List<Widget> _contenido(BuildContext context) {
    final textos = Textos.of(context);
    return switch (_paso) {
      .cargando => const [Center(child: CircularProgressIndicator())],
      .sinConexion => [
        Text(textos.errorPerfil, textAlign: .center),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: () => unawaited(_cargar()),
          child: Text(textos.reintentar),
        ),
      ],
      .edad => [
        _Titulo(textos.fechaNacimientoTitulo),
        Text(textos.fechaNacimientoDetalle, textAlign: .center),
        const SizedBox(height: 24),
        _BotonPrincipal(
          ocupado: _ocupado,
          onPressed: _elegirFecha,
          texto: textos.elegirFecha,
        ),
      ],
      .sinEdad => [
        _Titulo(textos.sinEdadTitulo),
        Text(textos.sinEdadDetalle, textAlign: .center),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(textos.volverInicio),
        ),
      ],
      .terminos => [
        _Titulo(textos.terminosTitulo),
        Text(textos.terminosResumen, textAlign: .center),
        const SizedBox(height: 16),
        for (final (pagina, texto) in [
          (PaginaLegal.terminos, textos.verTerminos),
          (PaginaLegal.privacidad, textos.verPrivacidad),
        ])
          TextButton.icon(
            onPressed: () => unawaited(_abrir(pagina)),
            icon: const HugeIcon(icon: HugeIcons.strokeRoundedLinkSquare02),
            label: Text(texto),
          ),
        const SizedBox(height: 16),
        _BotonPrincipal(
          ocupado: _ocupado,
          onPressed: _aceptar,
          texto: textos.aceptarTerminos,
        ),
      ],
      .perfil => [
        _Titulo(textos.perfilTitulo),
        TextField(
          controller: _apodo,
          enabled: !_ocupado,
          autocorrect: false,
          enableSuggestions: false,
          textInputAction: .done,
          maxLength: maximoDelApodo,
          onChanged: (_) {
            if (_errorApodo != null) setState(() => _errorApodo = null);
          },
          onSubmitted: (_) => unawaited(_guardar()),
          decoration: InputDecoration(
            border: const OutlineInputBorder(),
            labelText: textos.apodo,
            helperText: textos.apodoAyuda(minimoDelApodo, maximoDelApodo),
            helperMaxLines: 4,
            errorText: _errorApodo,
            errorMaxLines: 4,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          textos.avatar,
          style: Theme.of(context).textTheme.titleMedium,
          textAlign: .center,
        ),
        const SizedBox(height: 8),
        Wrap(
          alignment: .center,
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final avatar in Avatar.values)
              _OpcionAvatar(
                avatar,
                elegido: avatar == _avatar,
                onTap: _ocupado ? null : () => setState(() => _avatar = avatar),
              ),
          ],
        ),
        const SizedBox(height: 24),
        _BotonPrincipal(
          ocupado: _ocupado,
          onPressed: _guardar,
          texto: textos.continuar,
        ),
      ],
    };
  }
}

class _Titulo extends StatelessWidget {
  final String texto;

  const _Titulo(this.texto);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const .only(bottom: 16),
    child: Semantics(
      header: true,
      child: Text(
        texto,
        style: Theme.of(context).textTheme.headlineSmall,
        textAlign: .center,
      ),
    ),
  );
}

/// El botón del paso, o un indicador mientras se guarda.
class _BotonPrincipal extends StatelessWidget {
  final bool ocupado;
  final Future<void> Function() onPressed;
  final String texto;

  const _BotonPrincipal({
    required this.ocupado,
    required this.onPressed,
    required this.texto,
  });

  @override
  Widget build(BuildContext context) => ocupado
      ? const Center(child: CircularProgressIndicator())
      : FilledButton(
          onPressed: () => unawaited(onPressed()),
          child: Padding(
            padding: const .symmetric(vertical: 8),
            child: Text(texto, textAlign: .center),
          ),
        );
}

class _OpcionAvatar extends StatelessWidget {
  final Avatar avatar;
  final bool elegido;
  final VoidCallback? onTap;

  const _OpcionAvatar(this.avatar, {required this.elegido, this.onTap});

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      selected: elegido,
      inMutuallyExclusiveGroup: true,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          padding: const .all(4),
          decoration: BoxDecoration(
            shape: .circle,
            border: .all(
              width: 3,
              color: elegido
                  ? Theme.of(context).colorScheme.primary
                  : Colors.transparent,
            ),
          ),
          child: DibujoAvatar(avatar),
        ),
      ),
    ),
  );
}
