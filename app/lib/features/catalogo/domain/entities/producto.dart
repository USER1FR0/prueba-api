class Producto {
  final int idProducto;
  final int idServicio;
  final int? idCatTipoServicio;
  final int? tipoFront;
  final String nombre;
  final String servicio;
  final double? precio;
  final String? tipoReferencia;
  final String? legend;

  const Producto({
    required this.idProducto,
    required this.idServicio,
    required this.nombre,
    required this.servicio,
    this.idCatTipoServicio,
    this.tipoFront,
    this.precio,
    this.tipoReferencia,
    this.legend,
  });

  /// tipoFront 1 = recarga (monto fijo + telefono). 2 = servicio (referencia).
  bool get esRecarga => tipoFront == 1;
  bool get esServicio => tipoFront == 2;

  /// Canjeables (tarjetas de regalo, etc.): no requieren telefono del usuario.
  bool get esCanjeable => idCatTipoServicio == 10 || idCatTipoServicio == 11;
}
