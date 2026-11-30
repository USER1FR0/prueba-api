import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/widgets/estado_vista.dart';
import '../providers/admin_providers.dart';

class AdminUsuariosPage extends ConsumerWidget {
  const AdminUsuariosPage({super.key});

  Future<void> _toggle(BuildContext context, WidgetRef ref, int id, bool activo) async {
    try {
      await ref.read(adminRepositoryProvider).cambiarEstatusUsuario(id, !activo);
      ref.invalidate(usuariosAdminProvider);
    } on ApiException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.mensaje)));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(usuariosAdminProvider);
    final filtro = ref.watch(usuariosFiltroProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Usuarios')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: SegmentedButton<bool?>(
              segments: const [
                ButtonSegment(value: null, label: Text('Todos')),
                ButtonSegment(value: true, label: Text('Activos')),
                ButtonSegment(value: false, label: Text('Inactivos')),
              ],
              selected: {filtro},
              onSelectionChanged: (s) =>
                  ref.read(usuariosFiltroProvider.notifier).state = s.first,
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async => ref.invalidate(usuariosAdminProvider),
              child: async.when(
                loading: () => EstadoVista.cargando(),
                error: (e, _) => EstadoVista.error(e.toString(),
                    onReintentar: () => ref.invalidate(usuariosAdminProvider)),
                data: (lista) => lista.isEmpty
                    ? EstadoVista.vacio('Sin usuarios')
                    : ListView.separated(
                        itemCount: lista.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, i) {
                          final u = lista[i];
                          return ListTile(
                            title: Text(u.correo),
                            subtitle: Text('ID ${u.id}'),
                            trailing: Switch(
                              value: u.activo,
                              onChanged: (_) => _toggle(context, ref, u.id, u.activo),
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
