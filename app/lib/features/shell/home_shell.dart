import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../auth/presentation/providers/auth_providers.dart';
import '../catalogo/presentation/pages/catalogo_page.dart';
import '../cuenta/presentation/pages/inicio_page.dart';
import '../transaccion/presentation/pages/historial_page.dart';

/// Contenedor principal tras iniciar sesion. Navbar inferior (web y movil) y
/// confirmacion al cerrar sesion. El cierre por inactividad lo maneja
/// InactividadWrapper a nivel de toda la app.
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});
  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _index = 0;

  static const _titulos = ['Inicio', 'Catalogo', 'Historial'];
  final _paginas = const [InicioPage(), CatalogoPage(), HistorialPage()];

  Future<void> _confirmarLogout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cerrar sesion'),
        content: const Text('¿Seguro que quieres cerrar sesion?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Cerrar sesion')),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(authControllerProvider.notifier).logout();
      if (mounted) context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    final sesion = ref.watch(authControllerProvider).sesion;
    final esAdmin = sesion?.esAdmin ?? false;

    return Scaffold(
      appBar: AppBar(
        title: Text(_titulos[_index]),
        actions: [
          if (esAdmin)
            IconButton(
              tooltip: 'Administracion',
              icon: const Icon(Icons.admin_panel_settings_outlined),
              onPressed: () => context.push('/admin'),
            ),
          IconButton(
              tooltip: 'Cerrar sesion', icon: const Icon(Icons.logout), onPressed: _confirmarLogout),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: IndexedStack(index: _index, children: _paginas),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Inicio'),
          NavigationDestination(
              icon: Icon(Icons.storefront_outlined), selectedIcon: Icon(Icons.storefront), label: 'Catalogo'),
          NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: 'Historial'),
        ],
      ),
    );
  }
}
