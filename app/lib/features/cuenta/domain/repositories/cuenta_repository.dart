import '../entities/cuenta.dart';

abstract class CuentaRepository {
  Future<List<Cuenta>> misCuentas();
}
