import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/estado_vista.dart';
import 'perfil_providers.dart';

class PerfilPage extends ConsumerWidget {
  const PerfilPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(miPerfilProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi perfil'),
        actions: [
          IconButton(
            tooltip: 'Editar',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => context.push('/perfil/editar'),
          ),
        ],
      ),
      body: async.when(
        loading: () => EstadoVista.cargando(),
        error: (e, _) => EstadoVista.error(e.toString(), onReintentar: () => ref.invalidate(miPerfilProvider)),
        data: (p) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Center(
                  child: CircleAvatar(
                    radius: 36,
                    backgroundColor: const Color(0xFFEDF1F7),
                    child: Text(
                      p.nombreCompleto.isNotEmpty ? p.nombreCompleto[0] : '?',
                      style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: AppTheme.azul),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Center(child: Text(p.nombreCompleto, style: Theme.of(context).textTheme.titleLarge)),
                Center(child: Text(p.correo, style: const TextStyle(color: AppTheme.gris))),
                const SizedBox(height: 18),
                AppCard(
                  child: Column(
                    children: [
                      _fila('Telefono', p.telefonoMovil ?? '-'),
                      _fila('CURP', p.curp ?? '-'),
                      _fila('RFC', p.rfc ?? '-'),
                      _fila('Ocupacion', p.ocupacion ?? '-'),
                      _fila('Domicilio', p.domicilio),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _fila(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 92, child: Text(k, style: const TextStyle(color: AppTheme.gris))),
            Expanded(child: Text(v, style: const TextStyle(fontWeight: FontWeight.w600))),
          ],
        ),
      );
}
