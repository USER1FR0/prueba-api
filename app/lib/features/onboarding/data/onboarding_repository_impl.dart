import '../../../core/network/dio_client.dart';
import '../domain/entities/codigo_postal_info.dart';
import '../domain/entities/disponibilidad.dart';
import '../domain/entities/registro_cliente.dart';
import '../domain/repositories/onboarding_repository.dart';
import 'models/codigo_postal_model.dart';

class OnboardingRepositoryImpl implements OnboardingRepository {
  final DioClient _client;
  OnboardingRepositoryImpl(this._client);

  @override
  Future<CodigoPostalInfo> consultarCp(String cp) async {
    final datos = await _client.get('/codigos-postales/$cp');
    return CodigoPostalModel.fromJson(datos as Map<String, dynamic>);
  }

  @override
  Future<void> registrar(RegistroCliente registro) async {
    await _client.post('/clientes', data: registro.toJson());
  }

  @override
  Future<void> verificarRegistro(String correo, String codigo) async {
    await _client.post('/auth/verificar-registro', data: {'correo': correo, 'codigo': codigo});
  }

  @override
  Future<void> reenviarRegistro(String correo) async {
    await _client.post('/auth/reenviar-registro', data: {'correo': correo});
  }


  @override
  Future<Disponibilidad> disponibilidad({String? correo, String? curp, String? rfc}) async {
    final q = <String, dynamic>{};
    if (correo != null && correo.isNotEmpty) q['correo'] = correo;
    if (curp != null && curp.isNotEmpty) q['curp'] = curp;
    if (rfc != null && rfc.isNotEmpty) q['rfc'] = rfc;
    final d = await _client.get('/clientes/disponibilidad', query: q) as Map<String, dynamic>;
    return Disponibilidad(
      correo: (d['correoDisponible'] as bool?) ?? true,
      curp: (d['curpDisponible'] as bool?) ?? true,
      rfc: (d['rfcDisponible'] as bool?) ?? true,
    );
  }

}
