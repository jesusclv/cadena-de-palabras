import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:motor/motor.dart';

import '../l10n/textos.dart';
import 'campo_palabra.dart';
import 'controlador_partida.dart';
import 'marcador.dart';

/// Una partida entre dos personas en este teléfono (RF-12, RF-15).
///
/// Al cerrarse devuelve `true` si quieren jugar otra vez.
class PantallaPartida extends StatefulWidget {
  final Diccionario diccionario;
  final Jugador primerTurno;
  final Map<Jugador, String> nombres;

  const PantallaPartida({
    super.key,
    required this.diccionario,
    required this.primerTurno,
    required this.nombres,
  });

  @override
  State<PantallaPartida> createState() => _PantallaPartidaState();
}

class _PantallaPartidaState extends State<PantallaPartida> {
  late final ControladorPartida _controlador;
  late final AppLifecycleListener _cicloDeVida;
  bool _confirmando = false;

  @override
  void initState() {
    super.initState();
    _controlador = ControladorPartida(
      diccionario: widget.diccionario,
      primerTurno: widget.primerTurno,
    )..addListener(_cerrarConfirmacion);
    _cicloDeVida = AppLifecycleListener(
      onHide: _controlador.alSalir,
      onShow: _controlador.alVolver,
    );
  }

  @override
  void dispose() {
    _cicloDeVida.dispose();
    _controlador.dispose();
    super.dispose();
  }

  String _nombre(Jugador jugador) => widget.nombres[jugador]!;

  /// Pregunta a quien tiene el teléfono si se rinde (RF-10). El reloj no se
  /// detiene, para que abrir la pregunta no sirva de pausa.
  Future<void> _confirmarRendicion() async {
    final quien = _controlador.activo;
    _confirmando = true;
    final seRinde = await showDialog<bool>(
      context: context,
      builder: (context) {
        final textos = Textos.of(context);
        return AlertDialog(
          title: Text(textos.rendirsePregunta(_nombre(quien))),
          content: Text(textos.rendirseDetalle(_nombre(quien.rival))),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(textos.rendirse),
            ),
          ],
        );
      },
    );
    _confirmando = false;
    if (mounted && (seRinde ?? false)) _controlador.rendirse(quien);
  }

  /// Si la partida termina con la pregunta abierta, ya no tiene sentido.
  void _cerrarConfirmacion() {
    if (_confirmando && _controlador.fase == FasePartida.terminada) {
      _confirmando = false;
      Navigator.of(context).pop(false);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controlador,
    builder: (context, _) {
      final textos = Textos.of(context);
      final terminada = _controlador.fase == FasePartida.terminada;
      return PopScope<bool>(
        canPop: terminada,
        onPopInvokedWithResult: (salio, _) {
          if (!salio) unawaited(_confirmarRendicion());
        },
        child: Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: Text(
              terminada
                  ? textos.juegoLocal
                  : textos.turnoDe(_nombre(_controlador.activo)),
            ),
            actions: [
              if (!terminada)
                IconButton(
                  onPressed: _confirmarRendicion,
                  icon: const Icon(Icons.flag_outlined),
                  tooltip: textos.rendirse,
                ),
            ],
          ),
          body: SafeArea(
            child: ListView(
              padding: const .all(16),
              children: [
                Marcador(
                  partida: _controlador.partida,
                  nombres: widget.nombres,
                  activo: terminada ? null : _controlador.activo,
                ),
                const SizedBox(height: 16),
                ...switch (_controlador.fase) {
                  FasePartida.eligiendoLetra => _eleccion(context, textos),
                  FasePartida.transicion => _transicion(context, textos),
                  FasePartida.turno => _turno(context, textos),
                  FasePartida.terminada => _resultado(context, textos),
                },
              ],
            ),
          ),
        ),
      );
    },
  );

  List<Widget> _eleccion(BuildContext context, Textos textos) {
    final partida = _controlador.partida;
    final elige = _nombre(partida.eligeLetra);
    return [
      // Después de la primera, solo se elige letra tras perder una vida, y
      // elige quien la perdió (JR-11).
      if (partida.seq > 1) ...[
        Semantics(
          liveRegion: true,
          child: Text(textos.perdioVida(elige), textAlign: .center),
        ),
        const SizedBox(height: 16),
      ],
      Text(
        textos.eligeLetra(elige, _nombre(partida.turnoDe)),
        style: Theme.of(context).textTheme.titleLarge,
        textAlign: .center,
      ),
      const SizedBox(height: 8),
      CuentaRegresiva(_controlador.segundos),
      const SizedBox(height: 16),
      Wrap(
        alignment: .center,
        spacing: 16,
        runSpacing: 16,
        children: [
          for (final letra in partida.opciones)
            FilledButton.tonal(
              style: FilledButton.styleFrom(
                minimumSize: const Size(72, 72),
                padding: const .symmetric(horizontal: 8),
                textStyle: Theme.of(context).textTheme.headlineMedium,
              ),
              onPressed: () => _controlador.elegirLetra(letra),
              child: LetraGrande(letra),
            ),
        ],
      ),
    ];
  }

  // No muestra la letra: se ve cuando arranca el reloj, y así los 3 s no son
  // tiempo extra para pensar.
  List<Widget> _transicion(BuildContext context, Textos textos) => [
    _campo(listo: false),
    const SizedBox(height: 32),
    const Icon(Icons.phonelink_ring_outlined, size: 64),
    const SizedBox(height: 16),
    Semantics(
      liveRegion: true,
      child: Text(
        textos.pasaTelefono(_nombre(_controlador.activo)),
        style: Theme.of(context).textTheme.headlineMedium,
        textAlign: .center,
      ),
    ),
    const SizedBox(height: 16),
    CuentaRegresiva(_controlador.segundos, urgente: false),
  ];

  List<Widget> _turno(BuildContext context, Textos textos) {
    final partida = _controlador.partida;
    return [
      // Con letra muy grande, la cuenta regresiva baja de línea (RNF-14).
      Wrap(
        alignment: .spaceEvenly,
        crossAxisAlignment: .center,
        children: [
          LetraGrande(
            partida.letraObjetivo!,
            style: Theme.of(context).textTheme.displayLarge,
          ),
          CuentaRegresiva(_controlador.segundos),
        ],
      ),
      const SizedBox(height: 16),
      _campo(listo: true),
      const SizedBox(height: 24),
      ..._palabras(context, textos),
    ];
  }

  /// El campo es el mismo en la transición y en el turno, y uno nuevo y vacío
  /// en el siguiente.
  Widget _campo({required bool listo}) => CampoPalabra(
    key: ValueKey(_controlador.partida.seq),
    listo: listo,
    letra: _controlador.partida.letraObjetivo!.toUpperCase(),
    rechazo: _controlador.rechazo,
    alEnviar: _controlador.jugar,
  );

  List<Widget> _resultado(BuildContext context, Textos textos) {
    final partida = _controlador.partida;
    final Desenlace(:ganador, :motivo) = partida.desenlace!;
    return [
      Semantics(
        liveRegion: true,
        child: Text(
          ganador == null ? textos.empate : textos.gana(_nombre(ganador)),
          style: Theme.of(context).textTheme.headlineLarge,
          textAlign: .center,
        ),
      ),
      const SizedBox(height: 8),
      Text(switch (motivo) {
        MotivoFin.sinVidas => textos.finSinVidas(_nombre(ganador!.rival)),
        MotivoFin.rendicion => textos.finRendicion(_nombre(ganador!.rival)),
        MotivoFin.limiteDePalabras => textos.finLimite(
          partida.configuracion.limiteDePalabras,
        ),
        MotivoFin.sinLetrasViables => textos.finSinLetras,
      }, textAlign: .center),
      const SizedBox(height: 24),
      FilledButton(
        onPressed: () => Navigator.of(context).pop(true),
        child: Text(textos.jugarOtraVez),
      ),
      const SizedBox(height: 8),
      OutlinedButton(
        onPressed: () => Navigator.of(context).pop(false),
        child: Text(textos.volverInicio),
      ),
      const SizedBox(height: 24),
      ..._palabras(context, textos),
    ];
  }

  /// Las palabras usadas, de la más reciente a la más antigua (RF-15).
  List<Widget> _palabras(BuildContext context, Textos textos) {
    final partida = _controlador.partida;
    return [
      Text(
        textos.palabrasUsadas(
          partida.palabras.length,
          partida.configuracion.limiteDePalabras,
        ),
        style: Theme.of(context).textTheme.titleSmall,
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final jugada in partida.palabras.reversed)
            Chip(label: Text(jugada.palabra)),
        ],
      ),
    ];
  }
}
