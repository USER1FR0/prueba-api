import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/estado_vista.dart';
import '../../../cuenta/domain/entities/cuenta.dart';
import '../../../transaccion/domain/entities/estado_transaccion.dart';
import '../../../transaccion/presentation/pages/comprobante_page.dart';
import '../../domain/entities/cliente_resumen.dart';
import '../providers/admin_providers.dart';

/// Vista unificada "Cliente 360" del ejecutivo: datos + tabs Cuentas / Compras.
class AdminClienteDetallePage extends ConsumerWidget {
  final ClienteResumen cliente;
  const AdminClienteDetallePage({super.key, required this.cliente});

  Future<void> _baja(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Dar de baja'),
        content: Text('Se dara de baja a ${cliente.nombreCompleto} (cliente, usuario y cuentas).'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Dar de baja')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(adminRepositoryProvider).bajaCliente(cliente.id);
      ref.invalidate(clientesAdminProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Cliente dado de baja')));
        context.pop();
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Cliente'),
          actions: [
            if (cliente.activo)
              IconButton(
                tooltip: 'Dar de baja',
                icon: const Icon(Icons.person_off_outlined),
                onPressed: () => _baja(context, ref),
              ),
          ],
        ),
        body: Column(
          children: [
            // Encabezado
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [AppTheme.navy, AppTheme.navy2]),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: Colors.white,
                      child: Text(_iniciales(cliente.nombreCompleto),
                          style: const TextStyle(color: AppTheme.navy, fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(cliente.nombreCompleto,
                              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 2),
                          Text(cliente.correo,
                              style: const TextStyle(color: AppTheme.azulClaro, fontSize: 13)),
                          const SizedBox(height: 6),
                          Chip(
                            label: Text(cliente.activo ? 'Activo' : 'Inactivo'),
                            visualDensity: VisualDensity.compact,
                            backgroundColor: cliente.activo ? AppTheme.exito : AppTheme.gris,
                            labelStyle: const TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const TabBar(
              labelColor: AppTheme.azul,
              indicatorColor: AppTheme.azul,
              tabs: [
                Tab(text: 'Cuentas'),
                Tab(text: 'Historial de compras'),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _tabCuentas(context, ref),
                  _tabCompras(context, ref),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabCuentas(BuildContext context, WidgetRef ref) {
    final cuentas = ref.watch(cuentasDeClienteProvider(cliente.id));
    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(cuentasDeClienteProvider(cliente.id)),
      child: cuentas.when(
        loading: () => EstadoVista.cargando(),
        error: (e, _) => ListView(children: [Padding(padding: const EdgeInsets.all(24), child: Text('No se pudieron cargar las cuentas: $e', style: const TextStyle(color: AppTheme.error)))]),
        data: (lista) => lista.isEmpty
            ? EstadoVista.vacio('Sin cuentas')
            : ListView(
                padding: const EdgeInsets.all(16),
                children: lista.map((c) => _cuentaCard(context, c)).toList(),
              ),
      ),
    );
  }

  Widget _tabCompras(BuildContext context, WidgetRef ref) {
    final historial = ref.watch(historialDeClienteProvider(cliente.id));
    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(historialDeClienteProvider(cliente.id)),
      child: historial.when(
        loading: () => EstadoVista.cargando(),
        error: (e, _) => ListView(children: [Padding(padding: const EdgeInsets.all(24), child: Text('No se pudo cargar el historial: $e', style: const TextStyle(color: AppTheme.error)))]),
        data: (lista) => lista.isEmpty
            ? EstadoVista.vacio('Sin compras')
            : ListView(
                padding: const EdgeInsets.all(16),
                children: lista.map((t) {
                  final est = t.estado;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      title: Text(t.nombreProducto ?? t.servicio ?? 'Operacion',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('${est.etiqueta}  -  ${_fecha(t.fecha)}'),
                      trailing: Text('\$${t.monto.toStringAsFixed(2)}',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      onTap: () => context.push('/comprobante', extra: ComprobanteArgs(t)),
                    ),
                  );
                }).toList(),
              ),
      ),
    );
  }

  Widget _cuentaCard(BuildContext context, Cuenta c) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.account_balance_wallet_outlined, color: AppTheme.azul),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(c.numeroCuenta, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                      const SizedBox(height: 2),
                      Text('Saldo disponible', style: const TextStyle(color: AppTheme.gris, fontSize: 12)),
                      Text('\$${c.saldo.toStringAsFixed(2)}',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20, color: AppTheme.navy)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: () => context.push('/admin/asignar-saldo', extra: c),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Abonar saldo'),
            ),
          ],
        ),
      ),
    );
  }

  static String _iniciales(String s) {
    final p = s.trim().split(RegExp(r'\s+'));
    if (p.isEmpty || p.first.isEmpty) return 'C';
    final a = p.first.substring(0, 1);
    final b = p.length > 1 && p[1].isNotEmpty ? p[1].substring(0, 1) : '';
    return (a + b).toUpperCase();
  }

  static String _fecha(DateTime? d) {
    if (d == null) return '-';
    String dd(int n) => n.toString().padLeft(2, '0');
    return '${dd(d.day)}/${dd(d.month)}/${d.year} ${dd(d.hour)}:${dd(d.minute)}';
  }
}
