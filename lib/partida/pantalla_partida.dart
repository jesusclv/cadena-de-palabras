import 'dart:async';

import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:motor/motor.dart';

import '../l10n/textos.dart';
import 'campo_palabra.dart';
import 'controlador_partida.dart';
import 'marcador.dart';

/// Una partida contra el bot (RF-14, RF-15).
///
/// Al cerrarse devuelve `true` si la persona quiere jugar otra vez.
class PantallaPartida extends StatefulWidget {
  final Diccionario diccionario;
  final Bot bot;
  final Jugador primerTurno;
  final ConfiguracionPartida configuracion;

  const PantallaPartida({
    super.key,
    required this.diccionario,
    required this.bot,
    required this.primerTurno,
    this.configuracion = ConfiguracionPartida.contraBot,
  });

  @override
  State<PantallaPartida> createState() => _PantallaPartidaState();
}

class _PantallaPartidaState extends State<PantallaPartida> {
  late final ControladorPartida _controlador;
  late final AppLifecycleListener _cicloDeVida;
  final _lista = ScrollController();
  late int _seq;
  bool _confirmando = false;

  @override
  void initState() {
    super.initState();
    _controlador = ControladorPartida(
      bot: widget.bot,
      diccionario: widget.diccionario,
      primerTurno: widget.primerTurno,
      configuracion: widget.configuracion,
    )..addListener(_alCambiar);
    _seq = _controlador.partida.seq;
    // En segundo plano o con la pantalla apagada (RF-14).
    _cicloDeVida = AppLifecycleListener(onHide: _controlador.pausar);
  }

  @override
  void dispose() {
    _cicloDeVida.dispose();
    _controlador.dispose();
    _lista.dispose();
    super.dispose();
  }

  /// Pregunta antes de rendirse (RF-10). El reloj no se detiene, para que abrir
  /// la pregunta no sirva de pausa.
  Future<void> _confirmarRendicion() async {
    _confirmando = true;
    final seRinde = await showDialog<bool>(
      context: context,
      builder: (context) {
        final textos = Textos.of(context);
        return AlertDialog(
          title: Text(textos.rendirsePregunta),
          content: Text(
            _controlador.enPausa
                ? textos.rendirseDetallePausa
                : textos.rendirseDetalle,
          ),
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
    if (mounted && (seRinde ?? false)) _controlador.rendirse();
  }

  void _alCambiar() {
    _cerrarConfirmacion();
    // Cada turno empieza arriba, con la letra y el reloj a la vista (RF-15).
    if (_controlador.partida.seq != _seq) {
      _seq = _controlador.partida.seq;
      if (_lista.hasClients) _lista.jumpTo(0);
    }
  }

  /// Si la partida termina o se pausa con la pregunta abierta, ya no tiene
  /// sentido. En pausa se puede volver a preguntar.
  void _cerrarConfirmacion() {
    if (_confirmando && (_controlador.terminada || _controlador.enPausa)) {
      _confirmando = false;
      Navigator.of(context).pop(false);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controlador,
    builder: (context, _) {
      final textos = Textos.of(context);
      final terminada = _controlador.terminada;
      final enPausa = _controlador.enPausa;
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
                  ? textos.partidaTerminada
                  : enPausa
                  ? textos.partidaEnPausa
                  : _controlador.activo == persona
                  ? textos.tuTurno
                  : textos.turnoDelBot,
            ),
            actions: [
              if (!terminada)
                IconButton(
                  onPressed: _confirmarRendicion,
                  icon: const HugeIcon(icon: HugeIcons.strokeRoundedFlag01),
                  tooltip: textos.rendirse,
                ),
            ],
          ),
          body: SafeArea(
            child: Stack(
              alignment: .topCenter,
              children: [
                ListView(
                  controller: _lista,
                  padding: const .all(16),
                  children: [
                    Marcador(
                      partida: _controlador.partida,
                      nombres: {persona: textos.tu, jugadorBot: textos.bot},
                      automatico: jugadorBot,
                      activo: terminada ? null : _controlador.activo,
                    ),
                    const SizedBox(height: 16),
                    ...switch (_controlador.partida.estado) {
                      _ when enPausa => _pausa(textos),
                      EstadoPartida.eligiendoLetra => _eleccion(
                        context,
                        textos,
                      ),
                      EstadoPartida.jugando => _turno(context, textos),
                      EstadoPartida.terminada => _resultado(context, textos),
                    },
                    // Mientras actúa el bot, o en pausa, el campo no se ve, pero mantiene
                    // abierto el teclado para el turno siguiente, o lo escrito.
                    if (!terminada && !_controlador.eligeLaPersona) _campo(),
                    if (!enPausa &&
                        _controlador.partida.estado !=
                            EstadoPartida.eligiendoLetra) ...[
                      const SizedBox(height: 24),
                      ..._palabras(context, textos),
                    ],
                  ],
                ),
                AvisoDeEtapa(_avisoDeEtapa(textos)),
              ],
            ),
          ),
        ),
      );
    },
  );

  String? _avisoDeEtapa(Textos textos) {
    final cambio = _controlador.cambioDeEtapa;
    if (cambio == null) return null;
    final (:nueva, :anterior) = cambio;
    return nueva.letras > anterior.letras
        ? textos.avisoLetras(nueva.letras)
        : textos.avisoTiempo(nueva.tiempo.inSeconds);
  }

  /// La letra y las palabras no se ven, para que la pausa no dé tiempo de
  /// pensar la jugada.
  List<Widget> _pausa(Textos textos) => [
    Semantics(
      liveRegion: true,
      child: Text(textos.pausaDetalle, textAlign: .center),
    ),
    const SizedBox(height: 24),
    FilledButton(
      onPressed: _controlador.continuar,
      child: Text(textos.continuar),
    ),
  ];

  List<Widget> _eleccion(BuildContext context, Textos textos) {
    final partida = _controlador.partida;
    final elijo = _controlador.eligeLaPersona;
    return [
      // Después de la primera, solo se elige letra tras perder una vida, y
      // elige quien la perdió (JR-11).
      if (partida.seq > 1) ...[
        Semantics(
          liveRegion: true,
          child: Text(
            elijo ? textos.perdisteVida : textos.botPerdioVida,
            textAlign: .center,
          ),
        ),
        const SizedBox(height: 16),
      ],
      Text(
        elijo ? textos.eligeLetra : textos.botEligeLetra,
        style: Theme.of(context).textTheme.titleLarge,
        textAlign: .center,
      ),
      const SizedBox(height: 8),
      CuentaRegresiva(_controlador.segundos, urgente: elijo),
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
              onPressed: elijo ? () => _controlador.elegirLetra(letra) : null,
              child: LetraGrande(letra),
            ),
        ],
      ),
    ];
  }

  List<Widget> _turno(BuildContext context, Textos textos) {
    final respondo = _controlador.respondeLaPersona;
    final palabraDelBot = _controlador.palabraDelBot;
    return [
      if (!respondo)
        Semantics(
          liveRegion: true,
          child: Text(
            textos.botPiensa,
            style: Theme.of(context).textTheme.titleLarge,
            textAlign: .center,
          ),
        )
      else if (palabraDelBot != null)
        Semantics(
          liveRegion: true,
          child: PalabraAnterior(
            frase: textos.botJugo(palabraDelBot),
            palabra: palabraDelBot,
            inicio: _controlador.partida.inicioObjetivo!,
          ),
        ),
      // Con letra muy grande, la cuenta regresiva baja de línea (RNF-14).
      Wrap(
        alignment: .spaceEvenly,
        crossAxisAlignment: .center,
        children: [
          LetraGrande(
            _controlador.partida.inicioObjetivo!,
            style: Theme.of(context).textTheme.displayLarge,
          ),
          CuentaRegresiva(_controlador.segundos, urgente: respondo),
        ],
      ),
      const SizedBox(height: 16),
    ];
  }

  Widget _campo() {
    final partida = _controlador.partida;
    return CampoPalabra(
      key: const ValueKey(CampoPalabra),
      listo: _controlador.respondeLaPersona && !_controlador.enPausa,
      enPausa: _controlador.enPausa,
      turno: partida.seq,
      inicio: partida.inicioObjetivo,
      rechazo: _controlador.rechazo,
      alEnviar: _controlador.jugar,
    );
  }

  List<Widget> _resultado(BuildContext context, Textos textos) {
    final partida = _controlador.partida;
    final Desenlace(:ganador, :motivo) = partida.desenlace!;
    return [
      Semantics(
        liveRegion: true,
        child: Text(
          switch (ganador) {
            null => textos.empate,
            persona => textos.ganaste,
            _ => textos.ganoElBot,
          },
          style: Theme.of(context).textTheme.headlineLarge,
          textAlign: .center,
        ),
      ),
      const SizedBox(height: 8),
      Text(switch (motivo) {
        MotivoFin.sinVidas when ganador == persona => textos.finBotSinVidas,
        MotivoFin.sinVidas => textos.finSinVidas,
        MotivoFin.rendicion => textos.finRendicion,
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
    ];
  }

  /// Las palabras usadas, de la más reciente a la más antigua (RF-15).
  List<Widget> _palabras(BuildContext context, Textos textos) {
    final partida = _controlador.partida;
    return [
      Text(
        textos.palabrasUsadas(partida.palabras.length),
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
