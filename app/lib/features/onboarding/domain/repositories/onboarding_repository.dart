import '../entities/codigo_postal_info.dart';
import '../entities/disponibilidad.dart';
import '../entities/registro_cliente.dart';

abstract class OnboardingRepository {
  Future<CodigoPostalInfo> consultarCp(String cp);
  Future<void> registrar(RegistroCliente registro);
  Future<void> verificarRegistro(String correo, String codigo);
  Future<void> reenviarRegistro(String correo);
  Future<Disponibilidad> disponibilidad({String? correo, String? curp, String? rfc});
}
