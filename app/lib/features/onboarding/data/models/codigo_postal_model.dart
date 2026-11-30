import '../../domain/entities/codigo_postal_info.dart';

class CodigoPostalModel {
  static CodigoPostalInfo fromJson(Map<String, dynamic> json) {
    return CodigoPostalInfo(
      codigoPostal: (json['codigoPostal'] as String?) ?? '',
      estado: json['estado'] as String?,
      municipio: json['municipio'] as String?,
      ciudad: json['ciudad'] as String?,
      pais: json['pais'] as String?,
      colonias: (json['colonias'] as List?)?.map((e) => e.toString()).toList() ?? const [],
    );
  }
}
