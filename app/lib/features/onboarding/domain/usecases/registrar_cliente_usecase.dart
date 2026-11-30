import '../entities/registro_cliente.dart';
import '../repositories/onboarding_repository.dart';

class RegistrarClienteUseCase {
  final OnboardingRepository _repo;
  RegistrarClienteUseCase(this._repo);
  Future<void> call(RegistroCliente registro) => _repo.registrar(registro);
}
