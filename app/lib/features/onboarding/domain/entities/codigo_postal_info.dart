class CodigoPostalInfo {
  final String codigoPostal;
  final String? estado;
  final String? municipio;
  final String? ciudad;
  final String? pais;
  final List<String> colonias;

  const CodigoPostalInfo({
    required this.codigoPostal,
    this.estado,
    this.municipio,
    this.ciudad,
    this.pais,
    this.colonias = const [],
  });
}
