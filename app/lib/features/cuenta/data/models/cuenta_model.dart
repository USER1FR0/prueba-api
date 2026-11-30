import '../../domain/entities/cuenta.dart';

class CuentaModel {
  static Cuenta fromJson(Map<String, dynamic> json) {
    return Cuenta(
      numeroCuenta: json['numeroCuenta'] as String,
      saldo: (json['saldo'] as num?)?.toDouble() ?? 0,
      estatus: (json['estatus'] as String?) ?? 'ACTIVA',
    );
  }
}
