import '../../domain/entities/pre_auth.dart';
import '../../domain/entities/sesion.dart';

enum AuthStatus { inicial, cargando, otpPendiente, autenticado, error }

/// Estado de la autenticacion. Separa la interfaz de la logica (la UI solo lee esto).
class AuthState {
  final AuthStatus status;
  final PreAuth? preAuth;
  final Sesion? sesion;
  final String? error;

  /// true cuando el backend respondio 409: ya hay una sesion activa.
  final bool conflictoSesion;

  const AuthState({
    this.status = AuthStatus.inicial,
    this.preAuth,
    this.sesion,
    this.error,
    this.conflictoSesion = false,
  });

  AuthState copyWith({
    AuthStatus? status,
    PreAuth? preAuth,
    Sesion? sesion,
    String? error,
    bool? conflictoSesion,
  }) {
    return AuthState(
      status: status ?? this.status,
      preAuth: preAuth ?? this.preAuth,
      sesion: sesion ?? this.sesion,
      error: error,
      conflictoSesion: conflictoSesion ?? this.conflictoSesion,
    );
  }
}
