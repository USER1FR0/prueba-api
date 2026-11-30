import '../../../core/network/dio_client.dart';
import '../domain/entities/perfil_cliente.dart';
import '../domain/repositories/perfil_repository.dart';
import 'models/perfil_model.dart';

class PerfilRepositoryImpl implements PerfilRepository {
  final DioClient _client;
  PerfilRepositoryImpl(this._client);

  @override
  Future<PerfilCliente> miPerfil() async {
    final datos = await _client.get('/clientes/mi-perfil');
    return PerfilModel.fromJson(datos as Map<String, dynamic>);
  }

  @override
  Future<void> editarMiPerfil(Map<String, dynamic> cambios) async {
    await _client.patch('/clientes/mi-perfil', data: cambios);
  }
}
