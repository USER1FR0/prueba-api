import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/providers/auth_providers.dart';
import '../data/cuenta_repository_impl.dart';
import '../domain/entities/cuenta.dart';
import '../domain/repositories/cuenta_repository.dart';

final cuentaRepositoryProvider = Provider<CuentaRepository>(
    (ref) => CuentaRepositoryImpl(ref.read(dioClientProvider)));

/// Cuentas del cliente autenticado. autoDispose para refrescar al reentrar.
final misCuentasProvider = FutureProvider.autoDispose<List<Cuenta>>(
    (ref) => ref.read(cuentaRepositoryProvider).misCuentas());

/// Ocultar/mostrar saldos (ojito). true = visible.
final mostrarSaldoProvider = StateProvider<bool>((_) => true);
