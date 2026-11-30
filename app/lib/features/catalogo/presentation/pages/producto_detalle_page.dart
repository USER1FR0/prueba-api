import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/imagen_servicio.dart';
import '../../domain/entities/producto.dart';

class ProductoDetallePage extends StatelessWidget {
  final Producto producto;
  const ProductoDetallePage({super.key, required this.producto});

  String get _tipo => producto.esCanjeable
      ? 'Tarjeta regalo'
      : (producto.esRecarga ? 'Recarga' : (producto.esServicio ? 'Pago de servicio' : 'Servicio'));

  IconData get _icono => producto.esCanjeable
      ? Icons.card_giftcard
      : (producto.esRecarga ? Icons.smartphone : Icons.receipt_long);

  @override
  Widget build(BuildContext context) {
    final p = producto;
    return Scaffold(
      appBar: AppBar(title: Text(p.nombre)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // Cabecera
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppTheme.navy, AppTheme.grisAzul],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: ImagenServicio(
                          idServicio: p.idServicio,
                          esRecarga: p.esRecarga,
                          size: 52,
                          radio: 10),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.nombre,
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          Text(p.servicio,
                              style: TextStyle(color: Colors.white.withValues(alpha: 0.75))),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _badge(),
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Column(
                    children: [
                      _fila('Precio',
                          p.precio != null ? '\$${p.precio!.toStringAsFixed(2)}' : 'Monto variable'),
                      const Divider(height: 1),
                      _fila('Tipo', _tipo),
                      if (p.legend != null && p.legend!.isNotEmpty) ...[
                        const Divider(height: 1),
                        _fila('Nota', p.legend!),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: () => context.push('/compra', extra: p),
                icon: const Icon(Icons.shopping_cart_checkout),
                label: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('Comprar'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _badge() => Align(
        alignment: Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppTheme.azul.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(_icono, size: 16, color: AppTheme.azul),
              const SizedBox(width: 6),
              Text(_tipo,
                  style: const TextStyle(color: AppTheme.azul, fontWeight: FontWeight.w600, fontSize: 13)),
            ],
          ),
        ),
      );

  Widget _fila(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(k, style: const TextStyle(color: AppTheme.gris)),
            Flexible(
              child: Text(v,
                  textAlign: TextAlign.right,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      );
}
