import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:motor/motor.dart';

import '../l10n/textos.dart';

/// Donde se escribe la palabra, con un botón «ñ» para quien usa el teclado en
/// inglés, y el motivo si se rechaza (RF-16, JR-08).
class CampoPalabra extends StatefulWidget {
  /// Si le toca responder a la persona. Si no, el campo no se ve ni acepta
  /// texto, pero deja abierto el teclado para que esté listo desde el primer
  /// segundo del turno.
  final bool listo;

  /// Si la partida está en pausa (RF-14). El teclado se cierra y lo escrito se
  /// conserva; al continuar se abre otra vez.
  final bool enPausa;

  /// Cambia con cada turno, y entonces el campo se vacía.
  final int turno;

  /// Con qué debe empezar la palabra, o `null` si el bot aún no elige letra.
  final String? inicio;
  final MotivoRechazo? rechazo;

  /// Devuelve si la palabra se aceptó.
  final bool Function(String entrada) alEnviar;

  const CampoPalabra({
    super.key,
    required this.listo,
    required this.enPausa,
    required this.turno,
    required this.inicio,
    required this.rechazo,
    required this.alEnviar,
  });

  @override
  State<CampoPalabra> createState() => _CampoPalabraState();
}

class _CampoPalabraState extends State<CampoPalabra> {
  final _texto = TextEditingController();
  final _foco = FocusNode();

  @override
  void didUpdateWidget(CampoPalabra anterior) {
    super.didUpdateWidget(anterior);
    if (widget.turno != anterior.turno) _texto.clear();
    if (widget.enPausa != anterior.enPausa) {
      widget.enPausa ? _foco.unfocus() : _foco.requestFocus();
    }
  }

  @override
  void dispose() {
    _texto.dispose();
    _foco.dispose();
    super.dispose();
  }

  /// Escribe [letra] en el cursor, o en lugar de lo seleccionado.
  void _insertar(String letra) {
    final valor = _texto.value;
    final seleccion = valor.selection.isValid
        ? valor.selection
        : TextSelection.collapsed(offset: valor.text.length);
    _texto.value = TextEditingValue(
      text: valor.text.replaceRange(seleccion.start, seleccion.end, letra),
      selection: .collapsed(offset: seleccion.start + letra.length),
    );
    _foco.requestFocus();
  }

  void _enviar() {
    if (!widget.listo) return;
    if (!widget.alEnviar(_texto.text) && mounted) {
      // Seleccionada, para que la siguiente palabra la reemplace.
      _texto.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _texto.text.length,
      );
      _foco.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final textos = Textos.of(context);
    return _CampoOculto(
      oculto: !widget.listo,
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Row(
            crossAxisAlignment: .start,
            children: [
              Expanded(
                child: TextField(
                  controller: _texto,
                  focusNode: _foco,
                  autofocus: true,
                  // El teclado no debe corregir ni sugerir palabras.
                  autocorrect: false,
                  enableSuggestions: false,
                  enableIMEPersonalizedLearning: false,
                  inputFormatters: [
                    if (!widget.listo)
                      TextInputFormatter.withFunction(
                        (anterior, _) => anterior,
                      ),
                  ],
                  textInputAction: .send,
                  // Sin esto, enviar cerraría el teclado.
                  onEditingComplete: () {},
                  onSubmitted: (_) => _enviar(),
                  decoration: InputDecoration(
                    labelText: textos.palabraCon(_inicio),
                    border: const OutlineInputBorder(),
                    errorText: _motivo(textos),
                    errorMaxLines: 3,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Tocarlo cuenta como tocar el campo: el teclado sigue abierto.
              TextFieldTapRegion(
                child: Tooltip(
                  message: textos.insertarEnie,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(56, 56),
                      padding: .zero,
                      textStyle: Theme.of(context).textTheme.titleLarge,
                    ),
                    onPressed: () => _insertar(textos.letraEnie),
                    child: Text(textos.letraEnie),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextFieldTapRegion(
            child: FilledButton(onPressed: _enviar, child: Text(textos.enviar)),
          ),
        ],
      ),
    );
  }

  String get _inicio => widget.inicio?.toUpperCase() ?? '';

  String? _motivo(Textos textos) => switch (widget.rechazo) {
    null => null,
    MotivoRechazo.caracteresInvalidos => textos.rechazoCaracteres,
    MotivoRechazo.muyCorta => textos.rechazoCorta(longitudMinima),
    MotivoRechazo.inicioIncorrecto => textos.rechazoLetra(_inicio),
    MotivoRechazo.noEstaEnDiccionario => textos.rechazoDiccionario,
    MotivoRechazo.repetida => textos.rechazoRepetida,
  };
}

/// Un [Offstage] que tampoco desplaza la lista. Al cambiar el texto o el
/// teclado, el campo pide que se vea su cursor; si está oculto, la lista
/// bajaría y taparía la letra y el reloj (RF-15).
class _CampoOculto extends Offstage {
  const _CampoOculto({required bool oculto, super.child})
    : super(offstage: oculto);

  @override
  RenderOffstage createRenderObject(BuildContext context) =>
      _RenderCampoOculto(offstage: offstage);
}

class _RenderCampoOculto extends RenderOffstage {
  _RenderCampoOculto({super.offstage});

  @override
  void showOnScreen({
    RenderObject? descendant,
    Rect? rect,
    Duration duration = Duration.zero,
    Curve curve = Curves.ease,
  }) {
    if (offstage) return;
    super.showOnScreen(
      descendant: descendant,
      rect: rect,
      duration: duration,
      curve: curve,
    );
  }
}
