import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/widgets/estado_vista.dart';
import '../providers/admin_providers.dart';

class AdminCuentasPage extends ConsumerWidget {
  const AdminCuentasPage({super.key});

  Future<void> _crear(BuildContext context, WidgetRef ref) async {
    final clienteId = TextEditingController();
    final saldo = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Crear cuenta'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: clienteId,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(labelText: 'ID de cliente'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: saldo,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Saldo inicial (opcional)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Crear')),
        ],
      ),
    );
    if (ok != true) return;
    final id = int.tryParse(clienteId.text);
    if (id == null) return;
    try {
      await ref.read(adminRepositoryProvider).crearCuenta(id, double.tryParse(saldo.text));
      ref.invalidate(cuentasAdminProvider);
    } on ApiException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.mensaje)));
      }
    }
  }

  Future<void> _toggle(BuildContext context, WidgetRef ref, String numero, bool activa) async {
    try {
      await ref.read(adminRepositoryProvider)
          .cambiarEstatusCuenta(numero, activa ? 'INACTIVA' : 'ACTIVA');
      ref.invalidate(cuentasAdminProvider);
    } on ApiException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.mensaje)));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(cuentasAdminProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Cuentas')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _crear(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Crear'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search), hintText: 'Buscar por numero de cuenta'),
              onChanged: (v) => ref.read(cuentasBusquedaProvider.notifier).state = v,
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async => ref.invalidate(cuentasAdminProvider),
              child: async.when(
                loading: () => EstadoVista.cargando(),
                error: (e, _) => EstadoVista.error(e.toString(),
                    onReintentar: () => ref.invalidate(cuentasAdminProvider)),
                data: (lista) => lista.isEmpty
                    ? EstadoVista.vacio('Sin cuentas')
                    : ListView.separated(
                        itemCount: lista.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, i) {
                          final c = lista[i];
                          return ListTile(
                            title: Text(c.numeroCuenta),
                            subtitle: Text('\$${c.saldo.toStringAsFixed(2)}'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Asignar saldo',
                                  icon: const Icon(Icons.attach_money),
                                  onPressed: () => context.push('/admin/asignar-saldo', extra: c),
                                ),
                                Chip(
                                  label: Text(c.activa ? 'Activa' : 'Inactiva'),
                                  visualDensity: VisualDensity.compact,
                                ),
                                Switch(
                                  value: c.activa,
                                  onChanged: (_) => _toggle(context, ref, c.numeroCuenta, c.activa),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
