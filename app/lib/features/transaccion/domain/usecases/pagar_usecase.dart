import '../entities/compra_request.dart';
import '../entities/transaccion.dart';
import '../repositories/transaccion_repository.dart';

class PagarUseCase {
  final TransaccionRepository _repo;
  PagarUseCase(this._repo);
  Future<Transaccion> call(CompraRequest request) => _repo.pagar(request);
}
