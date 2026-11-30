import '../entities/pre_auth.dart';
import '../entities/sesion.dart';

/// Contrato de autenticacion (login en 2 pasos + logout).
abstract class AuthRepository {
  /// Paso 1: valida credenciales y dispara el envio del OTP.
  Future<PreAuth> login(String correo, String password);

  /// Paso 2: valida el OTP y abre sesion. [forzarSesion] cierra una sesion previa.
  Future<Sesion> verificarOtp(String preAuthToken, String codigo, {bool forzarSesion, bool confirmadoBiometrico});

  /// Cierra la sesion activa en el servidor y borra el token local.
  Future<void> logout();
}
