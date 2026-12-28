import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:motor/motor.dart';

import '../diccionario/carga_diccionario.dart';
import '../l10n/textos.dart';
import 'controlador_partida.dart';
import 'nivel.dart';
import 'pantalla_partida.dart';

/// Nivel del bot y sorteo antes de empezar (RF-14, JR-01).
///
/// Dice quién elige la primera letra antes de empezar, porque los 8 s de JR-02
/// corren desde que se toca el botón.
class PantallaPreparacion extends StatefulWidget {
  final Diccionarios diccionarios;

  const PantallaPreparacion({super.key, required this.diccionarios});

  @override
  State<PantallaPreparacion> createState() => _PantallaPreparacionState();
}

class _PantallaPreparacionState extends State<PantallaPreparacion> {
  NivelBot _nivel = NivelBot.facil;
  late Jugador _primerTurno;

  @override
  void initState() {
    super.initState();
    _sortear();
  }

  // El sorteo no tiene que coincidir con el servidor: es una partida local.
  void _sortear() =>
      _primerTurno = Jugador.values[Random().nextInt(Jugador.values.length)];

  Future<void> _empezar() async {
    final otraVez = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PantallaPartida(
          diccionario: widget.diccionarios.completo,
          bot: Bot(
            nivel: _nivel,
            comunes: widget.diccionarios.comunes,
            diccionario: widget.diccionarios.completo,
          ),
          primerTurno: _primerTurno,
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
    final estilos = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(textos.jugarContraBot)),
      body: SafeArea(
        child: ListView(
          padding: const .all(24),
          children: [
            Text(textos.nivelDelBot, style: estilos.titleMedium),
            RadioGroup<NivelBot>(
              groupValue: _nivel,
              onChanged: (nivel) => setState(() => _nivel = nivel!),
              child: Column(
                children: [
                  for (final nivel in NivelBot.values)
                    RadioListTile(
                      value: nivel,
                      title: Text(nivel.nombre(textos)),
                      contentPadding: .zero,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              _primerTurno == persona
                  ? textos.primeraLetraBot
                  : textos.primeraLetraPersona,
              style: estilos.titleMedium,
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: _empezar, child: Text(textos.empezar)),
          ],
        ),
      ),
    );
  }
}
