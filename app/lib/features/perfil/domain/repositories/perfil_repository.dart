import '../entities/perfil_cliente.dart';

abstract class PerfilRepository {
  Future<PerfilCliente> miPerfil();

  /// Actualiza datos basicos del propio cliente. [cambios] son solo los campos editados.
  Future<void> editarMiPerfil(Map<String, dynamic> cambios);
}
