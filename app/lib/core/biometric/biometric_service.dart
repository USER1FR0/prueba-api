import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:local_auth/local_auth.dart';

/// Autenticacion biometrica del dispositivo (huella / facial). Es un factor
/// LOCAL (desbloqueo/step-up): confirma al usuario ante el dispositivo, no ante
/// el servidor. En web no aplica, se omite.
class BiometricService {
  final LocalAuthentication _auth = LocalAuthentication();

  Future<bool> disponible() async {
    if (kIsWeb) return false;
    try {
      return await _auth.isDeviceSupported() && await _auth.canCheckBiometrics;
    } catch (_) {
      return false;
    }
  }

  /// Pide confirmacion biometrica. En web (o si no hay biometria) devuelve true
  /// para no bloquear el flujo.
  Future<bool> confirmar({String motivo = 'Confirma tu identidad para continuar'}) async {
    if (kIsWeb) return true;
    try {
      if (!await disponible()) return true;
      return await _auth.authenticate(
        localizedReason: motivo,
        options: const AuthenticationOptions(stickyAuth: true, biometricOnly: false),
      );
    } catch (_) {
      return false;
    }
  }
}
