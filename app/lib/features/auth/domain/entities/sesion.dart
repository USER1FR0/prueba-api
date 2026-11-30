/// Sesion autenticada tras verificar el segundo factor.
class Sesion {
  final String correo;
  final String token;
  final int expiraEnSegundos;
  final String rol; // CLIENTE | ADMIN

  const Sesion({
    required this.correo,
    required this.token,
    required this.expiraEnSegundos,
    this.rol = 'CLIENTE',
  });

  bool get esAdmin => rol == 'ADMIN';
}
