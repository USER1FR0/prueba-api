import 'package:flutter/material.dart';

/// Boton principal con estado de carga integrado.
class PrimaryButton extends StatelessWidget {
  final String texto;
  final VoidCallback? onPressed;
  final bool cargando;
  final IconData? icono;
  const PrimaryButton({
    super.key,
    required this.texto,
    required this.onPressed,
    this.cargando = false,
    this.icono,
  });

  @override
  Widget build(BuildContext context) {
    final hijo = cargando
        ? const SizedBox(
            height: 22, width: 22,
            child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
        : Text(texto);
    final onTap = cargando ? null : onPressed;
    if (icono != null && !cargando) {
      return FilledButton.icon(onPressed: onTap, icon: Icon(icono), label: Text(texto));
    }
    return FilledButton(onPressed: onTap, child: hijo);
  }
}
