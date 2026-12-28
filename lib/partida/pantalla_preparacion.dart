import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:motor/motor.dart';

import '../l10n/textos.dart';
import 'pantalla_partida.dart';

/// Nombres y sorteo antes de una partida entre dos personas (RF-12, JR-01).
///
/// Dice quién elige la primera letra antes de empezar, porque sus 8 s corren
/// desde que se toca el botón (JR-02).
class PantallaPreparacion extends StatefulWidget {
  final Diccionario diccionario;

  const PantallaPreparacion({super.key, required this.diccionario});

  @override
  State<PantallaPreparacion> createState() => _PantallaPreparacionState();
}

class _PantallaPreparacionState extends State<PantallaPreparacion> {
  /// Como el apodo de RF-02.
  static const _largoMaximo = 16;

  final _campos = {for (final j in Jugador.values) j: TextEditingController()};
  late Jugador _primerTurno;

  @override
  void initState() {
    super.initState();
    _sortear();
  }

  @override
  void dispose() {
    for (final campo in _campos.values) {
      campo.dispose();
    }
    super.dispose();
  }

  // El sorteo no tiene que coincidir con el servidor: es una partida local.
  void _sortear() =>
      _primerTurno = Jugador.values[Random().nextInt(Jugador.values.length)];

  String _nombre(Textos textos, Jugador jugador) {
    final escrito = _campos[jugador]!.text.trim();
    return escrito.isEmpty ? textos.jugador(jugador.index + 1) : escrito;
  }

  Future<void> _empezar(Textos textos) async {
    final otraVez = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PantallaPartida(
          diccionario: widget.diccionario,
          primerTurno: _primerTurno,
          nombres: {for (final j in Jugador.values) j: _nombre(textos, j)},
        ),
      ),
    );
    if (!mounted) return;
    if (otraVez ?? false) {
      setState(_sortear);
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final textos = Textos.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(textos.juegoLocal)),
      body: SafeArea(
        child: ListView(
          padding: const .all(24),
          children: [
            for (final jugador in Jugador.values) ...[
              TextField(
                controller: _campos[jugador],
                decoration: InputDecoration(
                  labelText: textos.jugador(jugador.index + 1),
                  border: const OutlineInputBorder(),
                  counterText: '',
                ),
                maxLength: _largoMaximo,
                textCapitalization: .words,
                textInputAction: jugador == .a ? .next : .done,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 16),
            ],
            Text(textos.nombresOpcionales),
            const SizedBox(height: 32),
            Text(
              textos.primeraLetra(
                _nombre(textos, _primerTurno.rival),
                _nombre(textos, _primerTurno),
              ),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => _empezar(textos),
              child: Text(textos.empezar),
            ),
          ],
        ),
      ),
    );
  }
}
