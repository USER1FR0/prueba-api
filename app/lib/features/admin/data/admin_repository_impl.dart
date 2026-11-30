import '../../../core/config/app_config.dart';
import '../../../core/network/dio_client.dart';
import '../../cuenta/domain/entities/cuenta.dart';
import '../domain/entities/cliente_resumen.dart';
import '../domain/entities/usuario_resumen.dart';
import '../../transaccion/domain/entities/transaccion.dart';
import '../../transaccion/data/models/transaccion_model.dart';
import '../domain/repositories/admin_repository.dart';
import 'models/admin_models.dart';

class AdminRepositoryImpl implements AdminRepository {
  final DioClient _client;
  AdminRepositoryImpl(this._client);

  @override
  Future<List<ClienteResumen>> buscarClientes({String? texto}) async {
    final filtro = <String, dynamic>{'page': 0, 'size': 50};
    if (texto != null && texto.trim().isNotEmpty) filtro['nombre'] = texto.trim();
    final datos = await _client.post('/clientes/buscar', data: filtro);
    return (datos as List).map((e) => AdminModels.cliente(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<void> bajaCliente(int id) async {
    await _client.patch('/clientes/baja', data: {'id': id});
  }

  @override
  Future<List<Transaccion>> historialCliente(int clienteId) async {
    final datos = await _client.post('/transacciones/historial-cliente',
        data: {'clienteId': clienteId, 'page': 0, 'size': 50});
    return (datos as List).map((e) => TransaccionModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<List<Cuenta>> buscarCuentas({String? numeroCuenta, int? clienteId, String? estatus}) async {
    final filtro = <String, dynamic>{'page': 0, 'size': 50};
    if (numeroCuenta != null && numeroCuenta.isNotEmpty) filtro['numeroCuenta'] = numeroCuenta;
    if (clienteId != null) filtro['clienteId'] = clienteId;
    if (estatus != null) filtro['estatus'] = estatus;
    final datos = await _client.post('/cuentas/buscar', data: filtro);
    return (datos as List).map((e) => AdminModels.cuenta(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<void> crearCuenta(int clienteId, double? saldoInicial) async {
    await _client.post('/cuentas', data: {
      'clienteId': clienteId,
      if (saldoInicial != null) 'saldoInicial': saldoInicial,
    });
  }

  @override
  Future<void> cambiarEstatusCuenta(String numeroCuenta, String estatus) async {
    await _client.patch('/cuentas', data: {'numeroCuenta': numeroCuenta, 'estatus': estatus});
  }

  @override
  Future<void> asignarSaldo(String numeroCuenta, double monto, String codigoOtp,
      {bool confirmadoBiometrico = false}) async {
    await _client.post('/cuentas/asignar-saldo', data: {
      'numeroCuenta': numeroCuenta,
      'monto': monto,
      'codigoOtp': codigoOtp,
      'confirmadoBiometrico': confirmadoBiometrico,
    });
  }

  @override
  Future<List<UsuarioResumen>> buscarUsuarios({bool? activo}) async {
    final datos = await _client.post('/usuarios/buscar', data: {if (activo != null) 'activo': activo});
    return (datos as List).map((e) => AdminModels.usuario(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<void> cambiarEstatusUsuario(int id, bool activo) async {
    await _client.put('/usuarios/estatus', data: {'id': id, 'activo': activo});
  }

  @override
  Future<int> sincronizarCatalogo() async {
    final datos = await _client.post('${AppConfig.baseUrl}/productos/sincronizar');
    if (datos is Map && datos['totalProductos'] != null) {
      return (datos['totalProductos'] as num).toInt();
    }
    return 0;
  }
}
