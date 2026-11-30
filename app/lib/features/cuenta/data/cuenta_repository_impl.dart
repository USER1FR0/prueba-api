import '../../../core/network/dio_client.dart';
import '../domain/entities/cuenta.dart';
import '../domain/repositories/cuenta_repository.dart';
import 'models/cuenta_model.dart';

class CuentaRepositoryImpl implements CuentaRepository {
  final DioClient _client;
  CuentaRepositoryImpl(this._client);

  @override
  Future<List<Cuenta>> misCuentas() async {
    final datos = await _client.get('/cuentas/mias');
    return (datos as List).map((e) => CuentaModel.fromJson(e as Map<String, dynamic>)).toList();
  }
}
