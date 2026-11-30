/// Datos para registrar un cliente (coincide con ClienteRequest del backend).
class RegistroCliente {
  final String nombre;
  final String? segundoNombre;
  final String apellidoPaterno;
  final String apellidoMaterno;
  final String fechaNacimiento; // yyyy-MM-dd
  final String curp;
  final String rfc;
  final String sexo; // MASCULINO | FEMENINO | OTRO
  final String nacionalidad;
  final String estadoCivil; // SOLTERO | CASADO | DIVORCIADO | VIUDO | UNION_LIBRE
  final String correo;
  final String telefonoMovil;
  final String? telefonoAlterno;
  final String? ocupacion;
  final String? empresa;
  final double? ingresoMensual;
  final String password;
  // Domicilio
  final String calle;
  final String numeroExterior;
  final String? numeroInterior;
  final String colonia;
  final String municipio;
  final String estado;
  final String codigoPostal;
  final String pais;

  const RegistroCliente({
    required this.nombre,
    required this.apellidoPaterno,
    required this.apellidoMaterno,
    required this.fechaNacimiento,
    required this.curp,
    required this.rfc,
    required this.sexo,
    required this.nacionalidad,
    required this.estadoCivil,
    required this.correo,
    required this.telefonoMovil,
    required this.password,
    required this.calle,
    required this.numeroExterior,
    required this.colonia,
    required this.municipio,
    required this.estado,
    required this.codigoPostal,
    required this.pais,
    this.segundoNombre,
    this.telefonoAlterno,
    this.ocupacion,
    this.empresa,
    this.ingresoMensual,
    this.numeroInterior,
  });

  Map<String, dynamic> toJson() => {
        'nombre': nombre,
        if (_has(segundoNombre)) 'segundoNombre': segundoNombre,
        'apellidoPaterno': apellidoPaterno,
        'apellidoMaterno': apellidoMaterno,
        'fechaNacimiento': fechaNacimiento,
        'curp': curp.toUpperCase(),
        'rfc': rfc.toUpperCase(),
        'sexo': sexo,
        'nacionalidad': nacionalidad,
        'estadoCivil': estadoCivil,
        'correo': correo,
        'telefonoMovil': telefonoMovil,
        if (_has(telefonoAlterno)) 'telefonoAlterno': telefonoAlterno,
        if (_has(ocupacion)) 'ocupacion': ocupacion,
        if (_has(empresa)) 'empresa': empresa,
        if (ingresoMensual != null) 'ingresoMensual': ingresoMensual,
        'password': password,
        'domicilio': {
          'calle': calle,
          'numeroExterior': numeroExterior,
          if (_has(numeroInterior)) 'numeroInterior': numeroInterior,
          'colonia': colonia,
          'municipio': municipio,
          'estado': estado,
          'codigoPostal': codigoPostal,
          'pais': pais,
        },
      };

  static bool _has(String? v) => v != null && v.trim().isNotEmpty;
}
