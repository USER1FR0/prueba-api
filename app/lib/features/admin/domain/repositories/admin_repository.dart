import '../../../cuenta/domain/entities/cuenta.dart';
import '../entities/cliente_resumen.dart';
import '../entities/usuario_resumen.dart';
import '../../../transaccion/domain/entities/transaccion.dart';

abstract class AdminRepository {
  Future<List<ClienteResumen>> buscarClientes({String? texto});
  Future<void> bajaCliente(int id);
  Future<List<Transaccion>> historialCliente(int clienteId);

  Future<List<Cuenta>> buscarCuentas({String? numeroCuenta, int? clienteId, String? estatus});
  Future<void> crearCuenta(int clienteId, double? saldoInicial);
  Future<void> cambiarEstatusCuenta(String numeroCuenta, String estatus);
  Future<void> asignarSaldo(String numeroCuenta, double monto, String codigoOtp,
      {bool confirmadoBiometrico});

  Future<List<UsuarioResumen>> buscarUsuarios({bool? activo});
  Future<void> cambiarEstatusUsuario(int id, bool activo);

  Future<int> sincronizarCatalogo();
}
