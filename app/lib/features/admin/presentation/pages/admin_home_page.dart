import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../perfil/presentation/perfil_providers.dart';
import '../../../auth/presentation/providers/auth_providers.dart';

class AdminHomePage extends ConsumerWidget {
  const AdminHomePage({super.key});

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cerrar sesion'),
        content: const Text('¿Seguro que quieres cerrar sesion?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Cerrar sesion')),
        ],
      ),
    );
    if (ok != true) return;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    await ref.read(authControllerProvider.notifier).logout();
    if (context.mounted) {
      Navigator.of(context, rootNavigator: true).pop(); // cierra el spinner
      context.go('/login');
    }
  }

  String _saludo() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Buenos dias';
    if (h < 19) return 'Buenas tardes';
    return 'Buenas noches';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final perfil = ref.watch(miPerfilProvider);
    final primerNombre = perfil.maybeWhen(
      data: (p) => (p.nombre ?? '').trim().isNotEmpty
          ? p.nombre!.trim().split(' ').first
          : (p.nombreCompleto.trim().isNotEmpty ? p.nombreCompleto.trim().split(' ').first : ''),
      orElse: () => '',
    );

    final items = [
      _Item('Clientes', Icons.people_alt_rounded, '/admin/clientes',
          'Gestiona clientes: datos, cuentas, saldo e historial'),
      _Item('Usuarios', Icons.manage_accounts_rounded, '/admin/usuarios',
          'Accesos y estatus de los usuarios'),
      _Item('Catalogo', Icons.sync_rounded, '/admin/catalogo',
          'Sincroniza y consulta el catalogo de productos'),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Administracion'),
        actions: [
          IconButton(
            tooltip: 'Cerrar sesion',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => _logout(context, ref),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Bienvenida
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [AppTheme.navy, AppTheme.navy2]),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${_saludo()},',
                        style: const TextStyle(color: AppTheme.azulClaro, fontSize: 14)),
                    const SizedBox(height: 2),
                    Text(primerNombre.isEmpty ? 'Ejecutivo' : primerNombre,
                        style: const TextStyle(
                            color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    const Text('Panel de administracion',
                        style: TextStyle(color: AppTheme.gris, fontSize: 13)),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Text('Gestion',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              const SizedBox(height: 10),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: MediaQuery.sizeOf(context).width >= 560 ? 3 : 1,
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: MediaQuery.sizeOf(context).width >= 560 ? 1.0 : 2.6,
                children: items
                    .map((it) => AppCard(
                          onTap: () => context.push(it.ruta),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(it.icono, size: 34,
                                  color: Theme.of(context).colorScheme.primary),
                              const SizedBox(height: 10),
                              Text(it.titulo,
                                  style: const TextStyle(fontWeight: FontWeight.w700)),
                              const SizedBox(height: 4),
                              Text(it.sub,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: AppTheme.gris, fontSize: 11)),
                            ],
                          ),
                        ))
                    .toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Item {
  final String titulo;
  final IconData icono;
  final String ruta;
  final String sub;
  _Item(this.titulo, this.icono, this.ruta, this.sub);
}
