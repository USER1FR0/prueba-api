import 'package:flutter/material.dart';

/// Placeholders consistentes para carga, error y vacio.
class EstadoVista {
  const EstadoVista._();

  static Widget cargando() => const Center(child: CircularProgressIndicator());

  static Widget error(String mensaje, {VoidCallback? onReintentar}) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded, size: 48, color: Colors.grey),
              const SizedBox(height: 12),
              Text(mensaje, textAlign: TextAlign.center),
              if (onReintentar != null) ...[
                const SizedBox(height: 16),
                FilledButton(onPressed: onReintentar, child: const Text('Reintentar')),
              ],
            ],
          ),
        ),
      );

  static Widget vacio(String mensaje, {IconData icono = Icons.inbox_rounded}) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icono, size: 48, color: Colors.grey),
            const SizedBox(height: 12),
            Text(mensaje, style: const TextStyle(color: Colors.grey)),
          ],
        ),
      );
}
