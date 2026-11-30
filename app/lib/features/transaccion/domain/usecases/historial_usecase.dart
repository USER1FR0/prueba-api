import '../entities/transaccion.dart';
import '../repositories/transaccion_repository.dart';

class HistorialUseCase {
  final TransaccionRepository _repo;
  HistorialUseCase(this._repo);
  Future<List<Transaccion>> call({int page = 0, int size = 20}) =>
      _repo.historial(page: page, size: size);
}
