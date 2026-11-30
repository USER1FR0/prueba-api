import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../router/app_router.dart';
import '../../features/auth/presentation/providers/auth_providers.dart';
import '../../features/auth/presentation/providers/auth_state.dart';

/// Cierra la sesion SOLO por inactividad (banca). Envuelve toda la app, asi que
/// cualquier interaccion en cualquier pantalla reinicia el contador.
/// 50s inactivo -> alerta con cuenta regresiva de 10s -> cierre (1 min total).
class InactividadWrapper extends ConsumerStatefulWidget {
  final Widget child;
  const InactividadWrapper({super.key, required this.child});
  @override
  ConsumerState<InactividadWrapper> createState() => _InactividadWrapperState();
}

class _InactividadWrapperState extends ConsumerState<InactividadWrapper> {
  static const _idle = Duration(seconds: 50);
  Timer? _timer;
  bool _avisoAbierto = false;
  bool _cerrandoPorSesion = false;

  @override
  void initState() {
    super.initState();
    _reiniciar();
    // Cuando una peticion autenticada recibe 401 (sesion abierta en otro dispositivo),
    // cerramos sesion y mandamos a login.
    ref.read(dioClientProvider).onSesionExpirada = _sesionExpirada;
  }

  void _sesionExpirada() {
    if (_cerrandoPorSesion || !_autenticado) return;
    _cerrandoPorSesion = true;
    _timer?.cancel();
    Future.microtask(() async {
      await ref.read(authControllerProvider.notifier).logout();
      ref.read(routerProvider).go('/login');
      final ctx = rootNavigatorKey.currentContext;
      if (ctx != null) {
        ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(
          content: Text('Tu sesion se abrio en otro dispositivo.'),
        ));
      }
      _cerrandoPorSesion = false;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  bool get _autenticado =>
      ref.read(authControllerProvider).status == AuthStatus.autenticado;

  void _reiniciar([_]) {
    _timer?.cancel();
    if (_avisoAbierto) return;
    _timer = Timer(_idle, _avisar);
  }

  Future<void> _cerrar() async {
    _timer?.cancel();
    await ref.read(authControllerProvider.notifier).logout();
    ref.read(routerProvider).go('/login');
  }

  Future<void> _avisar() async {
    final navCtx = rootNavigatorKey.currentContext;
    // Solo aplica si hay sesion y hay un Navigator disponible.
    if (_avisoAbierto || !mounted || !_autenticado || navCtx == null) {
      _reiniciar();
      return;
    }
    _avisoAbierto = true;
    final seguir = await showDialog<bool>(
      context: navCtx,
      barrierDismissible: false,
      builder: (_) => const _DialogoInactividad(),
    );
    _avisoAbierto = false;
    if (seguir == true) {
      _reiniciar();
    } else {
      await _cerrar();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _reiniciar,
      onPointerMove: _reiniciar,
      onPointerSignal: _reiniciar,
      child: widget.child,
    );
  }
}

class _DialogoInactividad extends StatefulWidget {
  const _DialogoInactividad();
  @override
  State<_DialogoInactividad> createState() => _DialogoInactividadState();
}

class _DialogoInactividadState extends State<_DialogoInactividad> {
  int _seg = 10;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _seg--);
      if (_seg <= 0) {
        t.cancel();
        if (mounted) Navigator.of(context).pop(false);
      }
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Sesion por expirar'),
      content: Text('Tu sesion se cerrara en $_seg s por inactividad. '
          '¿Deseas continuar conectado?'),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cerrar sesion')),
        FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Seguir conectado')),
      ],
    );
  }
}
