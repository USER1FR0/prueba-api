import '../../domain/entities/producto.dart';

class ProductoModel {
  static Producto fromJson(Map<String, dynamic> json) {
    return Producto(
      idProducto: (json['idProducto'] as num).toInt(),
      idServicio: (json['idServicio'] as num).toInt(),
      idCatTipoServicio: (json['idCatTipoServicio'] as num?)?.toInt(),
      tipoFront: (json['tipoFront'] as num?)?.toInt(),
      nombre: (json['producto'] as String?) ?? 'Producto',
      servicio: (json['servicio'] as String?) ?? '',
      precio: (json['precio'] as num?)?.toDouble(),
      tipoReferencia: json['tipoReferencia'] as String?,
      legend: json['legend'] as String?,
    );
  }
}
