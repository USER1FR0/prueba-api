import '../entities/codigo_postal_info.dart';
import '../repositories/onboarding_repository.dart';

class ConsultarCpUseCase {
  final OnboardingRepository _repo;
  ConsultarCpUseCase(this._repo);
  Future<CodigoPostalInfo> call(String cp) => _repo.consultarCp(cp);
}
