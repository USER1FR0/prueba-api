import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../theme/app_theme.dart';

/// Imagen del servicio GestoPago (via proxy del backend). Muestra un icono
/// de respaldo si no existe o no carga.
class ImagenServicio extends StatelessWidget {
  final int idServicio;
  final bool esRecarga;
  final double size;
  final double radio;

  const ImagenServicio({
    super.key,
    required this.idServicio,
    this.esRecarga = false,
    this.size = 44,
    this.radio = 10,
  });

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      height: size,
      width: size,
      decoration: BoxDecoration(
        color: AppTheme.azul.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(radio),
      ),
      child: Icon(esRecarga ? Icons.smartphone : Icons.receipt_long,
          color: AppTheme.azul, size: size * 0.5),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(radio),
      child: Image.network(
        AppConfig.imagenServicio(idServicio),
        height: size,
        width: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback,
        loadingBuilder: (ctx, child, progress) {
          if (progress == null) return child;
          return SizedBox(
            height: size,
            width: size,
            child: const Center(
              child: SizedBox(
                  height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2)),
            ),
          );
        },
      ),
    );
  }
}
