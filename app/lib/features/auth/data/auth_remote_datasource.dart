import '../../../core/network/dio_client.dart';
import '../domain/entities/pre_auth.dart';
import '../domain/entities/sesion.dart';
import 'models/login_response_model.dart';
import 'models/pre_auth_response_model.dart';

/// Llama a los endpoints de autenticacion del backend.
class AuthRemoteDataSource {
  final DioClient _client;
  AuthRemoteDataSource(this._client);

  Future<PreAuth> login(String correo, String password) async {
    final datos = await _client.post('/auth/login',
        data: {'correo': correo, 'password': password});
    return PreAuthResponseModel.fromJson(datos as Map<String, dynamic>);
  }

  Future<Sesion> verificarOtp(String preAuthToken, String codigo, bool forzarSesion,
      {bool confirmadoBiometrico = false}) async {
    final datos = await _client.post('/auth/verificar-otp', data: {
      'preAuthToken': preAuthToken,
      'codigo': codigo,
      'forzarSesion': forzarSesion,
      'confirmadoBiometrico': confirmadoBiometrico,
    });
    return LoginResponseModel.fromJson(datos as Map<String, dynamic>);
  }

  Future<void> logout() async {
    await _client.post('/auth/logout');
  }
}
