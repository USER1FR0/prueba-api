import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/onboarding_repository_impl.dart';
import '../../domain/entities/codigo_postal_info.dart';
import '../../domain/entities/disponibilidad.dart';
import '../../domain/entities/registro_cliente.dart';
import '../../domain/repositories/onboarding_repository.dart';
import '../../domain/usecases/consultar_cp_usecase.dart';
import '../../domain/usecases/registrar_cliente_usecase.dart';

final onboardingRepositoryProvider = Provider<OnboardingRepository>(
    (ref) => OnboardingRepositoryImpl(ref.read(dioClientProvider)));

final _consultarCpProvider =
    Provider((ref) => ConsultarCpUseCase(ref.read(onboardingRepositoryProvider)));
final _registrarProvider =
    Provider((ref) => RegistrarClienteUseCase(ref.read(onboardingRepositoryProvider)));

class RegistroState {
  final bool cpCargando;
  final CodigoPostalInfo? cpInfo;
  final String? cpError;
  final bool enviando;
  final bool exito;
  final String? error;

  const RegistroState({
    this.cpCargando = false,
    this.cpInfo,
    this.cpError,
    this.enviando = false,
    this.exito = false,
    this.error,
  });

  RegistroState copyWith({
    bool? cpCargando,
    CodigoPostalInfo? cpInfo,
    String? cpError,
    bool? enviando,
    bool? exito,
    String? error,
  }) =>
      RegistroState(
        cpCargando: cpCargando ?? this.cpCargando,
        cpInfo: cpInfo ?? this.cpInfo,
        cpError: cpError,
        enviando: enviando ?? this.enviando,
        exito: exito ?? this.exito,
        error: error,
      );
}

final registroControllerProvider =
    StateNotifierProvider.autoDispose<RegistroController, RegistroState>((ref) =>
        RegistroController(ref.read(_consultarCpProvider), ref.read(_registrarProvider),
            ref.read(onboardingRepositoryProvider)));

class RegistroController extends StateNotifier<RegistroState> {
  final ConsultarCpUseCase _consultarCp;
  final RegistrarClienteUseCase _registrar;
  final OnboardingRepository _repo;

  RegistroController(this._consultarCp, this._registrar, this._repo)
      : super(const RegistroState());

  /// Verifica duplicados (correo/CURP/RFC) por paso. Devuelve mensaje de error o null.
  Future<String?> checarDisponibilidad({String? correo, String? curp, String? rfc}) async {
    try {
      final d = await _repo.disponibilidad(correo: correo, curp: curp, rfc: rfc);
      if (!d.correo) return 'Ese correo ya esta registrado.';
      if (!d.curp) return 'Esa CURP ya esta registrada.';
      if (!d.rfc) return 'Ese RFC ya esta registrado.';
      return null;
    } on ApiException {
      return null; // si falla la verificacion, no bloqueamos (se valida de nuevo al enviar)
    }
  }

  Future<void> consultarCp(String cp) async {
    if (cp.length != 5) return;
    state = state.copyWith(cpCargando: true, cpError: null);
    try {
      final info = await _consultarCp(cp);
      state = state.copyWith(cpCargando: false, cpInfo: info, cpError: null);
    } on ApiException catch (e) {
      state = state.copyWith(cpCargando: false, cpError: e.mensaje);
    }
  }

  Future<void> registrar(RegistroCliente registro) async {
    state = state.copyWith(enviando: true, error: null);
    try {
      await _registrar(registro);
      state = state.copyWith(enviando: false, exito: true, error: null);
    } on ApiException catch (e) {
      final detalle = e.detalles.isNotEmpty ? e.detalles.first : e.mensaje;
      state = state.copyWith(enviando: false, error: detalle);
    }
  }
}

// ================= VERIFICACION DE CORREO =================
class VerificacionState {
  final bool cargando;
  final bool exito;
  final String? error;
  final String? info;
  const VerificacionState({this.cargando = false, this.exito = false, this.error, this.info});
}

final verificacionRegistroControllerProvider =
    StateNotifierProvider.autoDispose<VerificacionController, VerificacionState>(
        (ref) => VerificacionController(ref.read(onboardingRepositoryProvider)));

class VerificacionController extends StateNotifier<VerificacionState> {
  final OnboardingRepository _repo;
  VerificacionController(this._repo) : super(const VerificacionState());

  Future<void> verificar(String correo, String codigo) async {
    state = const VerificacionState(cargando: true);
    try {
      await _repo.verificarRegistro(correo, codigo);
      state = const VerificacionState(exito: true);
    } on ApiException catch (e) {
      state = VerificacionState(error: e.mensaje);
    }
  }

  Future<void> reenviar(String correo) async {
    try {
      await _repo.reenviarRegistro(correo);
      state = const VerificacionState(info: 'Te reenviamos el codigo.');
    } on ApiException catch (e) {
      state = VerificacionState(error: e.mensaje);
    }
  }
}
