import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/widgets/estado_vista.dart';
import '../providers/admin_providers.dart';

class AdminClientesPage extends ConsumerWidget {
  const AdminClientesPage({super.key});

  Future<void> _baja(BuildContext context, WidgetRef ref, int id, String nombre) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Dar de baja'),
        content: Text('Dar de baja logica a $nombre?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Dar de baja')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(adminRepositoryProvider).bajaCliente(id);
      ref.invalidate(clientesAdminProvider);
    } on ApiException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.mensaje)));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(clientesAdminProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Clientes')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/registro'),
        icon: const Icon(Icons.person_add),
        label: const Text('Alta'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search), hintText: 'Buscar por nombre'),
              onChanged: (v) => ref.read(clientesBusquedaProvider.notifier).state = v,
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async => ref.invalidate(clientesAdminProvider),
              child: async.when(
                loading: () => EstadoVista.cargando(),
                error: (e, _) => EstadoVista.error(e.toString(),
                    onReintentar: () => ref.invalidate(clientesAdminProvider)),
                data: (lista) => lista.isEmpty
                    ? EstadoVista.vacio('Sin clientes')
                    : ListView.separated(
                        itemCount: lista.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, i) {
                          final c = lista[i];
                          return ListTile(
                            onTap: () => context.push('/admin/cliente', extra: c),
                            title: Text(c.nombreCompleto),
                            subtitle: Text(c.correo),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Chip(
                                  label: Text(c.activo ? 'Activo' : 'Inactivo'),
                                  visualDensity: VisualDensity.compact,
                                ),
                                if (c.activo)
                                  IconButton(
                                    icon: const Icon(Icons.person_off_outlined),
                                    onPressed: () => _baja(context, ref, c.id, c.nombreCompleto),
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
