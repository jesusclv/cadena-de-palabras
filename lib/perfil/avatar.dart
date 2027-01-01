import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/textos.dart';

/// Los avatares que se pueden elegir (RF-02). En Firestore se guarda el nombre
/// del valor: no los renombres, y si cambias la lista cambia `firestore.rules`.
enum Avatar {
  gato(HugeIcons.strokeRoundedCat, Colors.orange),
  conejo(HugeIcons.strokeRoundedRabbit, Colors.pink),
  panda(HugeIcons.strokeRoundedPanda, Colors.blueGrey),
  pajaro(HugeIcons.strokeRoundedBird, Colors.lightBlue),
  pez(HugeIcons.strokeRoundedFish, Colors.blue),
  tortuga(HugeIcons.strokeRoundedTurtle, Colors.green),
  pulpo(HugeIcons.strokeRoundedOctopus, Colors.purple),
  caracol(HugeIcons.strokeRoundedSnail, Colors.brown),
  fantasma(HugeIcons.strokeRoundedGhost, Colors.indigo),
  cohete(HugeIcons.strokeRoundedRocket01, Colors.red),
  planeta(HugeIcons.strokeRoundedSaturn01, Colors.deepPurple),
  cactus(HugeIcons.strokeRoundedCactus, Colors.teal);

  final List<List<dynamic>> icono;
  final MaterialColor color;

  const Avatar(this.icono, this.color);

  /// `null` si no existe: por ejemplo, uno de una versión más nueva de la app.
  static Avatar? conNombre(Object? nombre) => values.asNameMap()[nombre];

  /// Para TalkBack (RNF-14).
  String descripcion(Textos textos) => switch (this) {
    gato => textos.avatarGato,
    conejo => textos.avatarConejo,
    panda => textos.avatarPanda,
    pajaro => textos.avatarPajaro,
    pez => textos.avatarPez,
    tortuga => textos.avatarTortuga,
    pulpo => textos.avatarPulpo,
    caracol => textos.avatarCaracol,
    fantasma => textos.avatarFantasma,
    cohete => textos.avatarCohete,
    planeta => textos.avatarPlaneta,
    cactus => textos.avatarCactus,
  };
}

/// El dibujo del avatar sobre un círculo de su color.
class DibujoAvatar extends StatelessWidget {
  final Avatar avatar;
  final double tamano;

  const DibujoAvatar(this.avatar, {super.key, this.tamano = 56});

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: avatar.descripcion(Textos.of(context)),
    child: CircleAvatar(
      radius: tamano / 2,
      backgroundColor: avatar.color.shade100,
      child: HugeIcon(
        icon: avatar.icono,
        size: tamano * 0.6,
        color: avatar.color.shade900,
      ),
    ),
  );
}
