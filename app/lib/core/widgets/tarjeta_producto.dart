import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../theme/app_theme.dart';
import '../../features/catalogo/domain/entities/producto.dart';

/// Card "sandwich" de producto: banner con imagen arriba, info abajo.
/// [onTap] nulo -> solo lectura (ejecutivo).
class TarjetaProducto extends StatelessWidget {
  final Producto producto;
  final VoidCallback? onTap;
  const TarjetaProducto({super.key, required this.producto, this.onTap});

  String get _iniciales {
    final partes = producto.servicio.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (partes.isEmpty) return '?';
    if (partes.length == 1) {
      return partes.first.substring(0, partes.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return (partes[0][0] + partes[1][0]).toUpperCase();
  }

  String get _precio =>
      producto.precio != null ? '\$${producto.precio!.toStringAsFixed(2)}' : 'Monto variable';

  @override
  Widget build(BuildContext context) {
    final p = producto;
    final card = Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 104,
            width: double.infinity,
            color: const Color(0xFFF2F5F9),
            padding: const EdgeInsets.all(12),
            child: Image.network(
              AppConfig.imagenServicio(p.idServicio),
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppTheme.navy, AppTheme.grisAzul],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(_iniciales,
                    style: const TextStyle(
                        color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: 1)),
              ),
              loadingBuilder: (ctx, child, progress) => progress == null
                  ? child
                  : const Center(
                      child: SizedBox(
                          height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.nombre,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      const SizedBox(height: 2),
                      Text(p.servicio,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: AppTheme.gris, fontSize: 11)),
                    ],
                  ),
                  Text(_precio,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.azul)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return card;
    return InkWell(onTap: onTap, borderRadius: BorderRadius.circular(18), child: card);
  }
}
