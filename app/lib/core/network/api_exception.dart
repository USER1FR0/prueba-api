/// Error de negocio o comunicacion ya traducido desde la respuesta del backend.
class ApiException implements Exception {
  final int statusCode;
  final String mensaje;
  final List<String> detalles;

  ApiException(this.statusCode, this.mensaje, [this.detalles = const []]);

  /// 409: ya existe una sesion activa (exclusividad de sesion).
  bool get esSesionActiva => statusCode == 409;

  /// 401: token ausente, invalido, expirado o sesion finalizada.
  bool get esNoAutorizado => statusCode == 401;

  @override
  String toString() => mensaje;
}
