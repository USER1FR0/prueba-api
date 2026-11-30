import '../entities/sesion.dart';
import '../repositories/auth_repository.dart';

class VerificarOtpUseCase {
  final AuthRepository _repo;
  VerificarOtpUseCase(this._repo);

  Future<Sesion> call(String preAuthToken, String codigo,
          {bool forzarSesion = false, bool confirmadoBiometrico = false}) =>
      _repo.verificarOtp(preAuthToken, codigo,
          forzarSesion: forzarSesion, confirmadoBiometrico: confirmadoBiometrico);
}
