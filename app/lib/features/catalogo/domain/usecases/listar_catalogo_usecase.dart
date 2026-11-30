import '../entities/producto.dart';
import '../repositories/catalogo_repository.dart';

class ListarCatalogoUseCase {
  final CatalogoRepository _repo;
  ListarCatalogoUseCase(this._repo);
  Future<List<Producto>> call() => _repo.listar();
}
