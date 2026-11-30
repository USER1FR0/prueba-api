import '../entities/producto.dart';

abstract class CatalogoRepository {
  Future<List<Producto>> listar();
}
