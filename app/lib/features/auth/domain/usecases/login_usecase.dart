import '../entities/pre_auth.dart';
import '../repositories/auth_repository.dart';

class LoginUseCase {
  final AuthRepository _repo;
  LoginUseCase(this._repo);

  Future<PreAuth> call(String correo, String password) => _repo.login(correo, password);
}
