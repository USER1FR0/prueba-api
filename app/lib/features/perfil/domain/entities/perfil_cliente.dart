class PerfilCliente {
  final String nombreCompleto;
  final String correo;
  final String? curp;
  final String? rfc;
  final String? telefonoMovil;
  final String? telefonoAlterno;
  final String? ocupacion;
  final String domicilio; // texto para mostrar

  // Nombre (solo lectura aqui) + domicilio desglosado (editable):
  final String? nombre;
  final String? calle;
  final String? numeroExterior;
  final String? numeroInterior;
  final String? colonia;
  final String? municipio;
  final String? estado;
  final String? codigoPostal;
  final String? pais;

  const PerfilCliente({
    required this.nombreCompleto,
    required this.correo,
    required this.domicilio,
    this.curp,
    this.rfc,
    this.telefonoMovil,
    this.telefonoAlterno,
    this.ocupacion,
    this.nombre,
    this.calle,
    this.numeroExterior,
    this.numeroInterior,
    this.colonia,
    this.municipio,
    this.estado,
    this.codigoPostal,
    this.pais,
  });
}
