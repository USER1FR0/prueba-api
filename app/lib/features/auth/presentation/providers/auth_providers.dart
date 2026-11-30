import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/storage/token_storage.dart';
import '../../data/auth_remote_datasource.dart';
import '../../data/auth_repository_impl.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/login_usecase.dart';
import '../../domain/usecases/logout_usecase.dart';
import '../../domain/usecases/verificar_otp_usecase.dart';
import 'auth_state.dart';

// --- Inyeccion de dependencias (de abajo hacia arriba) ---
final tokenStorageProvider = Provider<TokenStorage>((_) => TokenStorage());

final dioClientProvider =
    Provider<DioClient>((ref) => DioClient(ref.read(tokenStorageProvider)));

final authRemoteDataSourceProvider =
    Provider<AuthRemoteDataSource>((ref) => AuthRemoteDataSource(ref.read(dioClientProvider)));

final authRepositoryProvider = Provider<AuthRepository>((ref) =>
    AuthRepositoryImpl(ref.read(authRemoteDataSourceProvider), ref.read(tokenStorageProvider)));

final _loginUseCaseProvider =
    Provider((ref) => LoginUseCase(ref.read(authRepositoryProvider)));
final _verificarOtpUseCaseProvider =
    Provider((ref) => VerificarOtpUseCase(ref.read(authRepositoryProvider)));
final _logoutUseCaseProvider =
    Provider((ref) => LogoutUseCase(ref.read(authRepositoryProvider)));

final authControllerProvider =
    StateNotifierProvider<AuthController, AuthState>((ref) => AuthController(
          ref.read(_loginUseCaseProvider),
          ref.read(_verificarOtpUseCaseProvider),
          ref.read(_logoutUseCaseProvider),
        ));

/// Orquesta el flujo de auth y expone solo [AuthState] a la UI.
class AuthController extends StateNotifier<AuthState> {
  final LoginUseCase _login;
  final VerificarOtpUseCase _verificar;
  final LogoutUseCase _logout;

  AuthController(this._login, this._verificar, this._logout)
      : super(const AuthState());

  Future<void> login(String correo, String password) async {
    state = state.copyWith(status: AuthStatus.cargando, error: null);
    try {
      final preAuth = await _login(correo.trim(), password);
      state = state.copyWith(status: AuthStatus.otpPendiente, preAuth: preAuth, error: null);
    } on ApiException catch (e) {
      state = state.copyWith(status: AuthStatus.error, error: e.mensaje);
    }
  }

  Future<void> verificar(String codigo, {bool forzarSesion = false, bool confirmadoBiometrico = false}) async {
    final preAuth = state.preAuth;
    if (preAuth == null) return;
    state = state.copyWith(status: AuthStatus.cargando, error: null, conflictoSesion: false);
    try {
      final sesion = await _verificar(preAuth.preAuthToken, codigo,
          forzarSesion: forzarSesion, confirmadoBiometrico: confirmadoBiometrico);
      state = state.copyWith(status: AuthStatus.autenticado, sesion: sesion, error: null);
    } on ApiException catch (e) {
      if (e.esSesionActiva) {
        // 409: hay una sesion activa; la UI preguntara si cerrar la anterior.
        state = state.copyWith(
            status: AuthStatus.otpPendiente, conflictoSesion: true, error: e.mensaje);
      } else {
        state = state.copyWith(status: AuthStatus.otpPendiente, error: e.mensaje);
      }
    }
  }

  Future<void> logout() async {
    await _logout();
    state = const AuthState();
  }

  void limpiarError() => state = state.copyWith(error: null, conflictoSesion: false);
}
