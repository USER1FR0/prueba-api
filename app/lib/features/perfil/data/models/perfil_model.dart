import '../../domain/entities/perfil_cliente.dart';

class PerfilModel {
  static PerfilCliente fromJson(Map<String, dynamic> j) {
    final nombre = [j['nombre'], j['segundoNombre'], j['apellidoPaterno'], j['apellidoMaterno']]
        .where((e) => e != null && e.toString().trim().isNotEmpty)
        .join(' ');
    final d = j['domicilio'] as Map<String, dynamic>?;
    final domicilio = d == null
        ? '-'
        : [
            d['calle'], d['numeroExterior'], d['colonia'], d['municipio'], d['estado'], d['codigoPostal']
          ].where((e) => e != null && e.toString().trim().isNotEmpty).join(', ');
    return PerfilCliente(
      nombreCompleto: nombre,
      correo: (j['correo'] as String?) ?? '',
      curp: j['curp'] as String?,
      rfc: j['rfc'] as String?,
      telefonoMovil: j['telefonoMovil'] as String?,
      telefonoAlterno: j['telefonoAlterno'] as String?,
      ocupacion: j['ocupacion'] as String?,
      domicilio: domicilio,
      nombre: j['nombre'] as String?,
      calle: d?['calle'] as String?,
      numeroExterior: d?['numeroExterior'] as String?,
      numeroInterior: d?['numeroInterior'] as String?,
      colonia: d?['colonia'] as String?,
      municipio: d?['municipio'] as String?,
      estado: d?['estado'] as String?,
      codigoPostal: d?['codigoPostal']?.toString(),
      pais: d?['pais'] as String?,
    );
  }
}
