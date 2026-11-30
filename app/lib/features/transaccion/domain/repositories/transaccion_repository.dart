import '../entities/compra_request.dart';
import '../entities/transaccion.dart';

abstract class TransaccionRepository {
  /// Ejecuta la compra. Devuelve la transaccion (APLICADA o EN_CONFIRMACION).
  /// Lanza ApiException en rechazo (422), proveedor no disponible (503), etc.
  Future<Transaccion> pagar(CompraRequest request);

  /// Historial de compras exitosas del usuario, paginado.
  Future<List<Transaccion>> historial({int page, int size});
}
