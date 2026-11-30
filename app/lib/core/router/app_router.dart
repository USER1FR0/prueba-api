import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/admin/presentation/pages/admin_asignar_saldo_page.dart';
import '../../features/admin/presentation/pages/admin_catalogo_page.dart';
import '../../features/admin/presentation/pages/admin_clientes_page.dart';
import '../../features/admin/presentation/pages/admin_cliente_detalle_page.dart';
import '../../features/admin/domain/entities/cliente_resumen.dart';
import '../../features/admin/presentation/pages/admin_cuentas_page.dart';
import '../../features/admin/presentation/pages/admin_home_page.dart';
import '../../features/admin/presentation/pages/admin_usuarios_page.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/otp_page.dart';
import '../../features/auth/presentation/providers/auth_providers.dart';
import '../../features/auth/presentation/providers/auth_state.dart';
import '../../features/catalogo/domain/entities/producto.dart';
import '../../features/cuenta/domain/entities/cuenta.dart';
import '../../features/catalogo/presentation/pages/producto_detalle_page.dart';
import '../../features/onboarding/presentation/pages/registro_page.dart';
import '../../features/onboarding/presentation/pages/verificar_registro_page.dart';
import '../../features/perfil/presentation/perfil_page.dart';
import '../../features/perfil/presentation/perfil_editar_page.dart';
import '../../features/shell/home_shell.dart';
import '../../features/transaccion/presentation/pages/comprobante_page.dart';
import '../../features/transaccion/presentation/pages/compra_page.dart';

/// Navigator raiz (para dialogos globales como la alerta de inactividad).
final rootNavigatorKey = GlobalKey<NavigatorState>();

/// Router con guard por sesion y por rol (las rutas /admin requieren ADMIN).
final routerProvider = Provider<GoRouter>((ref) {
  final refresco = ValueNotifier<int>(0);
  ref.listen(authControllerProvider.select((s) => s.status), (_, __) {
    refresco.value++;
  });
  ref.onDispose(refresco.dispose);

  const protegidas = {'/home', '/producto', '/compra', '/comprobante', '/perfil', '/perfil/editar'};

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/login',
    refreshListenable: refresco,
    routes: [
      GoRoute(path: '/login', builder: (_, __) => const LoginPage()),
      GoRoute(path: '/otp', builder: (_, __) => const OtpPage()),
      GoRoute(path: '/registro', builder: (_, __) => const RegistroPage()),
      GoRoute(path: '/verificar-registro', redirect: (_, st) => st.extra == null ? '/login' : null, builder: (_, s) => VerificarRegistroPage(correo: s.extra as String)),
      GoRoute(path: '/home', builder: (_, __) => const HomeShell()),
      GoRoute(path: '/producto', redirect: (_, st) => st.extra == null ? '/home' : null, builder: (_, s) => ProductoDetallePage(producto: s.extra as Producto)),
      GoRoute(path: '/compra', redirect: (_, st) => st.extra == null ? '/home' : null, builder: (_, s) => CompraPage(producto: s.extra as Producto)),
      GoRoute(
        path: '/comprobante',
        redirect: (_, st) => st.extra == null ? '/home' : null,
        builder: (_, s) => ComprobantePage(args: s.extra as ComprobanteArgs),
      ),
      GoRoute(path: '/perfil', builder: (_, __) => const PerfilPage()),
      GoRoute(path: '/perfil/editar', builder: (_, __) => const PerfilEditarPage()),
      GoRoute(path: '/admin', builder: (_, __) => const AdminHomePage()),
      GoRoute(path: '/admin/clientes', builder: (_, __) => const AdminClientesPage()),
      GoRoute(path: '/admin/cliente', redirect: (_, st) => st.extra == null ? '/admin/clientes' : null, builder: (_, s) => AdminClienteDetallePage(cliente: s.extra as ClienteResumen)),
      GoRoute(path: '/admin/cuentas', builder: (_, __) => const AdminCuentasPage()),
      GoRoute(path: '/admin/usuarios', builder: (_, __) => const AdminUsuariosPage()),
      GoRoute(path: '/admin/catalogo', builder: (_, __) => const AdminCatalogoPage()),
      GoRoute(path: '/admin/asignar-saldo', redirect: (_, st) => st.extra == null ? '/admin/clientes' : null, builder: (_, s) => AdminAsignarSaldoPage(cuenta: s.extra as Cuenta)),
    ],
    redirect: (context, state) {
      final est = ref.read(authControllerProvider);
      final autenticado = est.status == AuthStatus.autenticado;
      final esAdmin = est.sesion?.esAdmin ?? false;
      final loc = state.matchedLocation;
      final esRutaAdmin = loc.startsWith('/admin');

      if (!autenticado && (protegidas.contains(loc) || esRutaAdmin)) return '/login';
      // El ejecutivo vive en /admin: nunca el home de cliente ni las pantallas de auth.
      if (autenticado && esAdmin && (loc == '/home' || loc == '/login' || loc == '/otp')) return '/admin';
      if (autenticado && esRutaAdmin && !esAdmin) return '/home';
      if (autenticado && !esAdmin && (loc == '/login' || loc == '/otp')) return '/home';
      return null;
    },
  );
});
