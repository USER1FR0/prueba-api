import '../../domain/entities/estado_transaccion.dart';
import '../../domain/entities/transaccion.dart';

class TransaccionModel {
  static Transaccion fromJson(Map<String, dynamic> json) {
    return Transaccion(
      referenciaOperacion: (json['referenciaOperacion'] as String?) ?? '',
      estado: estadoDesde(json['estado'] as String?),
      numeroCuenta: (json['numeroCuenta'] as String?) ?? '',
      saldoCuenta: (json['saldoCuenta'] as num?)?.toDouble(),
      idServicio: (json['idServicio'] as num?)?.toInt() ?? 0,
      idProducto: (json['idProducto'] as num?)?.toInt() ?? 0,
      nombreProducto: json['nombreProducto'] as String?,
      servicio: json['servicio'] as String?,
      monto: (json['monto'] as num?)?.toDouble() ?? 0,
      numAutorizacion: json['numAutorizacion'] as String?,
      codigoProveedor: json['codigoProveedor'] as String?,
      fecha: json['fecha'] != null ? DateTime.tryParse(json['fecha'].toString()) : null,
    );
  }
}
