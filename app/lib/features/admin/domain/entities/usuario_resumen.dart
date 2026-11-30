class UsuarioResumen {
  final int id;
  final int? clienteId;
  final String correo;
  final bool activo;
  const UsuarioResumen({
    required this.id,
    required this.correo,
    required this.activo,
    this.clienteId,
  });
}
