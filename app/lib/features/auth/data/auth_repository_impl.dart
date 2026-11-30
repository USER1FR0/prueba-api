import '../../../core/storage/token_storage.dart';
import '../domain/entities/pre_auth.dart';
import '../domain/entities/sesion.dart';
import '../domain/repositories/auth_repository.dart';
import 'auth_remote_datasource.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource _remote;
  final TokenStorage _tokenStorage;

  AuthRepositoryImpl(this._remote, this._tokenStorage);

  @override
  Future<PreAuth> login(String correo, String password) =>
      _remote.login(correo, password);

  @override
  Future<Sesion> verificarOtp(String preAuthToken, String codigo,
      {bool forzarSesion = false, bool confirmadoBiometrico = false}) async {
    final sesion = await _remote.verificarOtp(preAuthToken, codigo, forzarSesion,
        confirmadoBiometrico: confirmadoBiometrico);
    await _tokenStorage.guardar(sesion.token);
    return sesion;
  }

  @override
  Future<void> logout() async {
    try {
      await _remote.logout();
    } finally {
      await _tokenStorage.borrar();
    }
  }
}
