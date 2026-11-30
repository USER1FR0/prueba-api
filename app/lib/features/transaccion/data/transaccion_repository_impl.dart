import '../../../core/network/dio_client.dart';
import '../domain/entities/compra_request.dart';
import '../domain/entities/transaccion.dart';
import '../domain/repositories/transaccion_repository.dart';
import 'models/transaccion_model.dart';

class TransaccionRepositoryImpl implements TransaccionRepository {
  final DioClient _client;
  TransaccionRepositoryImpl(this._client);

  @override
  Future<Transaccion> pagar(CompraRequest request) async {
    final datos = await _client.post('/transacciones', data: request.toJson());
    return TransaccionModel.fromJson(datos as Map<String, dynamic>);
  }

  @override
  Future<List<Transaccion>> historial({int page = 0, int size = 20}) async {
    final datos = await _client.post('/transacciones/historial',
        data: {'page': page, 'size': size});
    return (datos as List)
        .map((e) => TransaccionModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
