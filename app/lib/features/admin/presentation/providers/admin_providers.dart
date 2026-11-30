import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../cuenta/domain/entities/cuenta.dart';
import '../../data/admin_repository_impl.dart';
import '../../domain/entities/cliente_resumen.dart';
import '../../domain/entities/usuario_resumen.dart';
import '../../domain/repositories/admin_repository.dart';
import '../../../transaccion/domain/entities/transaccion.dart';

final adminRepositoryProvider = Provider<AdminRepository>(
    (ref) => AdminRepositoryImpl(ref.read(dioClientProvider)));

// Clientes
final clientesBusquedaProvider = StateProvider<String>((_) => '');
final clientesAdminProvider = FutureProvider.autoDispose<List<ClienteResumen>>((ref) {
  final texto = ref.watch(clientesBusquedaProvider);
  return ref.read(adminRepositoryProvider).buscarClientes(texto: texto);
});

// Cuentas
final cuentasBusquedaProvider = StateProvider<String>((_) => '');
final cuentasAdminProvider = FutureProvider.autoDispose<List<Cuenta>>((ref) {
  final t = ref.watch(cuentasBusquedaProvider);
  return ref.read(adminRepositoryProvider).buscarCuentas(numeroCuenta: t.isEmpty ? null : t);
});

// Usuarios
final usuariosFiltroProvider = StateProvider<bool?>((_) => null);
final usuariosAdminProvider = FutureProvider.autoDispose<List<UsuarioResumen>>((ref) {
  return ref.read(adminRepositoryProvider).buscarUsuarios(activo: ref.watch(usuariosFiltroProvider));
});


// ---- Cliente 360 (detalle del ejecutivo) ----
final cuentasDeClienteProvider =
    FutureProvider.autoDispose.family<List<Cuenta>, int>((ref, clienteId) {
  return ref.read(adminRepositoryProvider).buscarCuentas(clienteId: clienteId);
});

final historialDeClienteProvider =
    FutureProvider.autoDispose.family<List<Transaccion>, int>((ref, clienteId) {
  return ref.read(adminRepositoryProvider).historialCliente(clienteId);
});
