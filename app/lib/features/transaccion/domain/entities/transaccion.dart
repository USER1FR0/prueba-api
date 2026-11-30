import 'estado_transaccion.dart';

class Transaccion {
  final String referenciaOperacion;
  final EstadoTransaccion estado;
  final String numeroCuenta;
  final double? saldoCuenta;
  final int idServicio;
  final int idProducto;
  final String? nombreProducto;
  final String? servicio;
  final double monto;
  final String? numAutorizacion;
  final String? codigoProveedor;
  final DateTime? fecha;

  const Transaccion({
    required this.referenciaOperacion,
    required this.estado,
    required this.numeroCuenta,
    required this.idServicio,
    required this.idProducto,
    this.nombreProducto,
    this.servicio,
    required this.monto,
    this.saldoCuenta,
    this.numAutorizacion,
    this.codigoProveedor,
    this.fecha,
  });
}
