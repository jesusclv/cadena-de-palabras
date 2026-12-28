import 'package:material_ui/material_ui.dart';
import 'package:motor/motor.dart';

import '../l10n/textos.dart';

/// Nombre, vidas y puntos de cada jugador (RF-15).
class Marcador extends StatelessWidget {
  final Partida partida;
  final Map<Jugador, String> nombres;

  /// A quién se resalta, o `null` si la partida terminó.
  final Jugador? activo;

  const Marcador({
    super.key,
    required this.partida,
    required this.nombres,
    required this.activo,
  });

  @override
  Widget build(BuildContext context) {
    final textos = Textos.of(context);
    final tema = Theme.of(context);
    return Row(
      crossAxisAlignment: .start,
      children: [
        for (final jugador in Jugador.values)
          Expanded(
            child: Card.filled(
              color: jugador == activo
                  ? tema.colorScheme.primaryContainer
                  : null,
              child: Padding(
                padding: const .all(12),
                child: Column(
                  children: [
                    Text(
                      nombres[jugador]!,
                      style: tema.textTheme.titleMedium,
                      textAlign: .center,
                    ),
                    const SizedBox(height: 4),
                    Semantics(
                      label: textos.vidas(partida.vidas[jugador]!),
                      child: Wrap(
                        alignment: .center,
                        children: [
                          for (
                            var i = 0;
                            i < partida.configuracion.vidasIniciales;
                            i++
                          )
                            Icon(
                              i < partida.vidas[jugador]!
                                  ? Icons.favorite
                                  : Icons.favorite_border,
                              size: 20,
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      textos.puntos(partida.puntos[jugador]!),
                      textAlign: .center,
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Los segundos que faltan (RF-15). Cambia de color en los últimos 5.
class CuentaRegresiva extends StatelessWidget {
  static const _pocos = 5;

  final int segundos;
  final bool urgente;

  const CuentaRegresiva(this.segundos, {super.key, this.urgente = true});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Text(
      Textos.of(context).segundos(segundos),
      style: tema.textTheme.headlineMedium?.copyWith(
        color: urgente && segundos <= _pocos ? tema.colorScheme.error : null,
      ),
      textAlign: .center,
    );
  }
}

/// Una letra en mayúscula y minúscula: sola, la I se confunde con la l.
class LetraGrande extends StatelessWidget {
  final String letra;
  final TextStyle? style;

  const LetraGrande(this.letra, {super.key, this.style});

  @override
  Widget build(BuildContext context) {
    final mayuscula = letra.toUpperCase();
    return Text('$mayuscula $letra', style: style, semanticsLabel: mayuscula);
  }
}
