import '../../../core/config/app_config.dart';
import '../../../core/network/dio_client.dart';
import '../domain/entities/producto.dart';
import '../domain/repositories/catalogo_repository.dart';
import 'models/producto_model.dart';

class CatalogoRepositoryImpl implements CatalogoRepository {
  final DioClient _client;
  CatalogoRepositoryImpl(this._client);

  @override
  Future<List<Producto>> listar() async {
    // El catalogo vive en la raiz (/productos), no bajo /api/v1: URL absoluta.
    final datos = await _client.get('${AppConfig.baseUrl}/productos');
    return (datos as List).map((e) => ProductoModel.fromJson(e as Map<String, dynamic>)).toList();
  }
}
