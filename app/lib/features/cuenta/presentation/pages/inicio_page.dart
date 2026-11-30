import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/estado_vista.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/entities/cuenta.dart';
import '../cuenta_providers.dart';
import '../../../perfil/presentation/perfil_providers.dart';

/// Pantalla principal del cliente: saldo total protegido (ojito) y sus cuentas.
class InicioPage extends ConsumerWidget {
  const InicioPage({super.key});

  String _oculto(String real, bool mostrar) => mostrar ? real : '••••••';

  String _saludo() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Buenos dias';
    if (h < 19) return 'Buenas tardes';
    return 'Buenas noches';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(misCuentasProvider);
    final mostrar = ref.watch(mostrarSaldoProvider);
    final perfil = ref.watch(miPerfilProvider);
    final primerNombre = perfil.maybeWhen(
      data: (p) => (p.nombre ?? '').trim().isNotEmpty
          ? p.nombre!.trim().split(' ').first
          : (p.nombreCompleto.trim().isNotEmpty ? p.nombreCompleto.trim().split(' ').first : ''),
      orElse: () => '',
    );

    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(misCuentasProvider),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('${_saludo()},', style: const TextStyle(color: AppTheme.gris, fontSize: 14)),
          Text(primerNombre.isEmpty ? 'Bienvenido' : primerNombre,
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          async.when(
            loading: () => const SizedBox(height: 140, child: Center(child: CircularProgressIndicator())),
            error: (e, _) => EstadoVista.error(e.toString(), onReintentar: () => ref.invalidate(misCuentasProvider)),
            data: (cuentas) {
              final total = cuentas.fold<double>(0, (s, c) => s + c.saldo);
              return Column(
                children: [
                  _tarjetaSaldo(context, ref, total, mostrar),
                  const SizedBox(height: 18),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Mis cuentas', style: Theme.of(context).textTheme.titleMedium),
                  ),
                  const SizedBox(height: 8),
                  if (cuentas.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('No tienes cuentas activas.', style: TextStyle(color: AppTheme.gris)),
                    )
                  else
                    ...cuentas.map((c) => _cuentaTile(c, mostrar)),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () => context.push('/perfil'),
                    icon: const Icon(Icons.person_outline),
                    label: const Text('Mi perfil'),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _tarjetaSaldo(BuildContext context, WidgetRef ref, double total, bool mostrar) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.navy, AppTheme.grisAzul],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Saldo total', style: TextStyle(color: Colors.white70)),
              IconButton(
                icon: Icon(mostrar ? Icons.visibility : Icons.visibility_off, color: Colors.white70),
                onPressed: () => ref.read(mostrarSaldoProvider.notifier).state = !mostrar,
              ),
            ],
          ),
          Text(
            mostrar ? '\$${total.toStringAsFixed(2)}' : '\$ ••••••',
            style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }

  Widget _cuentaTile(Cuenta c, bool mostrar) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              const CircleAvatar(
                backgroundColor: Color(0xFFEDF1F7),
                child: Icon(Icons.account_balance_wallet_outlined, color: AppTheme.azul),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(c.numeroCuenta, style: const TextStyle(fontWeight: FontWeight.w600)),
                    Text(c.estatus, style: const TextStyle(color: AppTheme.gris, fontSize: 12)),
                  ],
                ),
              ),
              Text(
                mostrar ? '\$${c.saldo.toStringAsFixed(2)}' : '••••••',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      );
}
