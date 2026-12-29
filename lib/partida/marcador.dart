import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:motor/motor.dart';

import '../l10n/textos.dart';

/// Nombre y vidas de cada jugador (RF-15).
class Marcador extends StatelessWidget {
  final Partida partida;
  final Map<Jugador, String> nombres;

  /// Quién no es una persona, o `null` si lo son los dos. Lleva un robot junto a
  /// su nombre, para que siempre se sepa (JR-16).
  final Jugador? automatico;

  /// A quién se resalta, o `null` si la partida terminó.
  final Jugador? activo;

  const Marcador({
    super.key,
    required this.partida,
    required this.nombres,
    required this.automatico,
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
                    Semantics(
                      label: jugador == automatico
                          ? textos.jugadorAutomatico
                          : null,
                      excludeSemantics: true,
                      child: HugeIcon(
                        icon: jugador == automatico
                            ? HugeIcons.strokeRoundedRobot01
                            : HugeIcons.strokeRoundedUser,
                      ),
                    ),
                    Text(
                      nombres[jugador]!,
                      style: tema.textTheme.titleMedium,
                      textAlign: .center,
                    ),
                    const SizedBox(height: 4),
                    Semantics(
                      label: textos.vidas(partida.vidas[jugador]!),
                      excludeSemantics: true,
                      child: Wrap(
                        alignment: .center,
                        children: [
                          for (
                            var i = 0;
                            i < partida.configuracion.vidasIniciales;
                            i++
                          )
                            // Una vida perdida cambia de forma, no solo de
                            // color (RNF-14).
                            i < partida.vidas[jugador]!
                                ? HugeIcon(
                                    icon: HugeIcons.strokeRoundedFavourite,
                                    color: tema.colorScheme.error,
                                    size: 20,
                                  )
                                : const HugeIcon(
                                    icon: HugeIcons.strokeRoundedHeartbreak,
                                    size: 20,
                                  ),
                        ],
                      ),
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

/// Las letras con que debe empezar la palabra (JR-06). Una sola va en mayúscula y
/// minúscula: sola, la I se confunde con la l.
class LetraGrande extends StatelessWidget {
  final String letras;
  final TextStyle? style;

  const LetraGrande(this.letras, {super.key, this.style});

  @override
  Widget build(BuildContext context) {
    final mayusculas = letras.toUpperCase();
    return Text(
      letras.length == 1 ? '$mayusculas $letras' : mayusculas,
      style: style,
      // TalkBack las dice una por una.
      semanticsLabel: mayusculas.split('').join(' '),
    );
  }
}

/// Una [frase] que contiene la [palabra] anterior, con las letras que hay que
/// usar resaltadas (JR-06).
class PalabraAnterior extends StatelessWidget {
  final String frase;
  final String palabra;

  /// Lo que se pide. Si salió del respaldo de JR-07 no está al final de la
  /// palabra, y no se resalta nada.
  final String inicio;

  const PalabraAnterior({
    super.key,
    required this.frase,
    required this.palabra,
    required this.inicio,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final fin = frase.lastIndexOf(palabra) + palabra.length;
    final desde = palabra.endsWith(inicio) ? fin - inicio.length : fin;
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: frase.substring(0, desde)),
          TextSpan(
            text: frase.substring(desde, fin),
            style: TextStyle(
              fontWeight: .bold,
              color: tema.colorScheme.onPrimary,
              backgroundColor: tema.colorScheme.primary,
            ),
          ),
          TextSpan(text: frase.substring(fin)),
        ],
      ),
      style: tema.textTheme.titleLarge,
      textAlign: .center,
    );
  }
}

/// Aviso breve al subir de etapa (JR-09). No recibe toques ni mueve lo demás.
class AvisoDeEtapa extends StatelessWidget {
  /// `null` si no hay nada que avisar.
  final String? texto;

  const AvisoDeEtapa(this.texto, {super.key});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final texto = this.texto;
    return IgnorePointer(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: texto == null
            ? const SizedBox.shrink()
            : Card(
                key: ValueKey(texto),
                color: tema.colorScheme.inverseSurface,
                elevation: 6,
                child: Padding(
                  padding: const .symmetric(horizontal: 24, vertical: 16),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      texto,
                      style: tema.textTheme.titleLarge?.copyWith(
                        color: tema.colorScheme.onInverseSurface,
                      ),
                      textAlign: .center,
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
