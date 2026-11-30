import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/biometric/biometric_service.dart';
import '../../../../core/network/api_exception.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/transaccion_repository_impl.dart';
import '../../domain/entities/compra_request.dart';
import '../../domain/entities/estado_transaccion.dart';
import '../../domain/entities/transaccion.dart';
import '../../domain/repositories/transaccion_repository.dart';
import '../../domain/usecases/historial_usecase.dart';
import '../../domain/usecases/pagar_usecase.dart';

final biometricServiceProvider = Provider<BiometricService>((_) => BiometricService());

final transaccionRepositoryProvider = Provider<TransaccionRepository>(
    (ref) => TransaccionRepositoryImpl(ref.read(dioClientProvider)));

final _pagarUseCaseProvider =
    Provider((ref) => PagarUseCase(ref.read(transaccionRepositoryProvider)));
final _historialUseCaseProvider =
    Provider((ref) => HistorialUseCase(ref.read(transaccionRepositoryProvider)));

// ================= COMPRA =================
enum CompraStatus { inicial, cargando, otpEnviado, aplicada, enConfirmacion, rechazada, error }

class CompraState {
  final CompraStatus status;
  final Transaccion? resultado;
  final String? mensaje;
  const CompraState({this.status = CompraStatus.inicial, this.resultado, this.mensaje});
}

final compraControllerProvider =
    StateNotifierProvider.autoDispose<CompraController, CompraState>((ref) => CompraController(
          ref.read(_pagarUseCaseProvider),
          ref.read(biometricServiceProvider),
          ref.read(transaccionRepositoryProvider),
        ));

class CompraController extends StateNotifier<CompraState> {
  final PagarUseCase _pagar;
  final BiometricService _biometric;
  final TransaccionRepository _repo;
  static final _uuid = Uuid();

  // Datos de la operacion en curso (se conservan entre pedir OTP y confirmar).
  CompraRequest? _pendiente;

  CompraController(this._pagar, this._biometric, this._repo) : super(const CompraState());

  /// Paso 1: valida e inicia la confirmacion. En movil usa biometria y ejecuta de una;
  /// en web solicita un OTP por correo y queda a la espera del codigo.
  Future<void> iniciar({
    required int idServicio,
    required int idProducto,
    required String numeroCuenta,
    required double monto,
    String? telefono,
    String? referencia,
  }) async {
    if (state.status == CompraStatus.cargando) return;

    _pendiente = CompraRequest(
      idempotencyKey: _uuid.v4(),
      numeroCuenta: numeroCuenta,
      idServicio: idServicio,
      idProducto: idProducto,
      monto: monto,
      telefono: telefono,
      referencia: referencia,
    );

    // Movil con biometria disponible: factor local -> ejecuta sin OTP.
    if (await _biometric.disponible()) {
      final ok = await _biometric.confirmar(motivo: 'Confirma tu compra');
      if (!ok) {
        state = const CompraState(status: CompraStatus.error, mensaje: 'No se confirmo tu identidad.');
        return;
      }
      await _ejecutar(confirmadoBiometrico: true);
      return;
    }

    // Web (o sin biometria): pedir el codigo de Google Authenticator (TOTP, offline).
    state = const CompraState(status: CompraStatus.otpEnviado);
  }

  /// Paso 2 (web): confirma con el codigo recibido por correo.
  void reiniciar() {
    _pendiente = null;
    state = const CompraState();
  }

  Future<void> confirmarOtp(String codigo) async {
    if (_pendiente == null) {
      state = const CompraState(status: CompraStatus.error, mensaje: 'La sesion de pago expiro. Intenta de nuevo.');
      return;
    }
    await _ejecutar(codigoOtp: codigo);
  }

  Future<void> _ejecutar({String? codigoOtp, bool confirmadoBiometrico = false}) async {
    final base = _pendiente!;
    final req = CompraRequest(
      idempotencyKey: base.idempotencyKey,
      numeroCuenta: base.numeroCuenta,
      idServicio: base.idServicio,
      idProducto: base.idProducto,
      monto: base.monto,
      telefono: base.telefono,
      referencia: base.referencia,
      codigoOtp: codigoOtp,
      confirmadoBiometrico: confirmadoBiometrico,
    );
    state = const CompraState(status: CompraStatus.cargando);
    try {
      final tx = await _pagar(req);
      switch (tx.estado) {
        case EstadoTransaccion.aplicada:
          state = CompraState(status: CompraStatus.aplicada, resultado: tx);
          break;
        case EstadoTransaccion.enConfirmacion:
          state = CompraState(status: CompraStatus.enConfirmacion, resultado: tx);
          break;
        case EstadoTransaccion.rechazada:
          // Rechazo del proveedor (saldo ya devuelto): es un RESULTADO, no un error.
          // Mostramos el comprobante real con el motivo.
          state = CompraState(status: CompraStatus.rechazada, resultado: tx);
          break;
        default:
          state = CompraState(status: CompraStatus.error, mensaje: 'Operacion en estado ${tx.estado.name}.');
      }
    } on ApiException catch (e) {
      // Rechazo del proveedor (422): es un resultado -> mostrar comprobante.
      if (e.statusCode == 422) {
        final rechazada = Transaccion(
          referenciaOperacion: base.idempotencyKey,
          estado: EstadoTransaccion.rechazada,
          numeroCuenta: base.numeroCuenta,
          idServicio: base.idServicio,
          idProducto: base.idProducto,
          monto: base.monto,
          fecha: DateTime.now(),
        );
        state = CompraState(status: CompraStatus.rechazada, resultado: rechazada, mensaje: e.mensaje);
        return;
      }
      // Si el codigo TOTP fue incorrecto, seguimos esperando el codigo (web).
      if (!confirmadoBiometrico) {
        state = CompraState(status: CompraStatus.otpEnviado, mensaje: e.mensaje);
      } else {
        state = CompraState(status: CompraStatus.error, mensaje: e.mensaje);
      }
    }
  }
}

// ================= HISTORIAL =================
class HistorialState {
  final List<Transaccion> items;
  final bool cargando;
  final bool hayMas;
  final String? error;
  final int page;
  const HistorialState({
    this.items = const [],
    this.cargando = false,
    this.hayMas = true,
    this.error,
    this.page = 0,
  });

  HistorialState copyWith({
    List<Transaccion>? items,
    bool? cargando,
    bool? hayMas,
    String? error,
    int? page,
  }) =>
      HistorialState(
        items: items ?? this.items,
        cargando: cargando ?? this.cargando,
        hayMas: hayMas ?? this.hayMas,
        error: error,
        page: page ?? this.page,
      );
}

final historialControllerProvider =
    StateNotifierProvider.autoDispose<HistorialController, HistorialState>(
        (ref) => HistorialController(ref.read(_historialUseCaseProvider))..cargarInicial());

class HistorialController extends StateNotifier<HistorialState> {
  final HistorialUseCase _historial;
  static const _size = 20;

  HistorialController(this._historial) : super(const HistorialState());

  Future<void> cargarInicial() async {
    state = const HistorialState(cargando: true);
    try {
      final datos = await _historial(page: 0, size: _size);
      state = HistorialState(items: datos, cargando: false, hayMas: datos.length == _size, page: 0);
    } on ApiException catch (e) {
      state = HistorialState(cargando: false, error: e.mensaje);
    }
  }

  Future<void> cargarMas() async {
    if (state.cargando || !state.hayMas) return;
    state = state.copyWith(cargando: true, error: null);
    try {
      final next = state.page + 1;
      final datos = await _historial(page: next, size: _size);
      state = state.copyWith(
        items: [...state.items, ...datos],
        cargando: false,
        hayMas: datos.length == _size,
        page: next,
      );
    } on ApiException catch (e) {
      state = state.copyWith(cargando: false, error: e.mensaje);
    }
  }
}
