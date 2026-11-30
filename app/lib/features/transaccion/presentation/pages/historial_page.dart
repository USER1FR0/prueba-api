import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/estado_transaccion.dart';
import '../../domain/entities/transaccion.dart';
import '../providers/transaccion_providers.dart';
import 'comprobante_page.dart';

class HistorialPage extends ConsumerWidget {
  const HistorialPage({super.key});

  String _fecha(DateTime? f) {
    if (f == null) return '';
    String dos(int n) => n.toString().padLeft(2, '0');
    return '${f.year}-${dos(f.month)}-${dos(f.day)} ${dos(f.hour)}:${dos(f.minute)}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estado = ref.watch(historialControllerProvider);
    final ctrl = ref.read(historialControllerProvider.notifier);

    if (estado.cargando && estado.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (estado.error != null && estado.items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 44, color: AppTheme.gris),
            const SizedBox(height: 8),
            Text(estado.error!),
            const SizedBox(height: 8),
            FilledButton(onPressed: ctrl.cargarInicial, child: const Text('Reintentar')),
          ],
        ),
      );
    }
    if (estado.items.isEmpty) {
      return RefreshIndicator(
        onRefresh: ctrl.cargarInicial,
        child: ListView(
          children: const [
            SizedBox(height: 120),
            Icon(Icons.receipt_long, size: 48, color: AppTheme.gris),
            SizedBox(height: 12),
            Center(child: Text('Aun no tienes operaciones.')),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: ctrl.cargarInicial,
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.metrics.pixels >= n.metrics.maxScrollExtent - 200) {
            ctrl.cargarMas();
          }
          return false;
        },
        child: ListView.separated(
          padding: const EdgeInsets.all(12),
          itemCount: estado.items.length + 1,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (_, i) {
            if (i == estado.items.length) {
              if (estado.cargando) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (estado.hayMas) {
                return Padding(
                  padding: const EdgeInsets.all(12),
                  child: Center(
                    child: OutlinedButton(
                        onPressed: ctrl.cargarMas, child: const Text('Cargar mas')),
                  ),
                );
              }
              return const SizedBox(height: 24);
            }
            final Transaccion t = estado.items[i];
            final e = t.estado;
            return Card(
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => context.push('/comprobante', extra: ComprobanteArgs(t)),
                child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: e.color.withValues(alpha: 0.12),
                      child: Icon(e.icono, color: e.color),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                    (t.nombreProducto ?? '').isNotEmpty
                                        ? t.nombreProducto!
                                        : 'Operacion',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                              ),
                              const SizedBox(width: 8),
                              _chipEstado(e),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text('\$${t.monto.toStringAsFixed(2)}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 15, color: AppTheme.azul)),
                          const SizedBox(height: 2),
                          Text('Ref: ${t.referenciaOperacion}',
                              style: const TextStyle(color: AppTheme.gris, fontSize: 12)),
                          Text(
                              'Aut: ${t.numAutorizacion ?? '-'}  ·  ${_fecha(t.fecha)}',
                              style: const TextStyle(color: AppTheme.gris, fontSize: 12)),
                          const SizedBox(height: 2),
                          const Text('Ver comprobante',
                              style: TextStyle(color: AppTheme.azul, fontSize: 12, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: AppTheme.gris),
                  ],
                ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _chipEstado(EstadoTransaccion e) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: e.color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(e.etiqueta,
            style: TextStyle(color: e.color, fontWeight: FontWeight.w600, fontSize: 12)),
      );
}
