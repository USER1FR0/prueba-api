class CompraRequest {
  final String idempotencyKey;
  final String numeroCuenta;
  final int idServicio;
  final int idProducto;
  final double monto;
  final String? telefono;
  final String? referencia;
  // Confirmacion 2FA
  final String? preAuthToken;
  final String? codigoOtp;
  final bool confirmadoBiometrico;

  const CompraRequest({
    required this.idempotencyKey,
    required this.numeroCuenta,
    required this.idServicio,
    required this.idProducto,
    required this.monto,
    this.telefono,
    this.referencia,
    this.preAuthToken,
    this.codigoOtp,
    this.confirmadoBiometrico = false,
  });

  Map<String, dynamic> toJson() => {
        'idempotencyKey': idempotencyKey,
        'numeroCuenta': numeroCuenta,
        'idServicio': idServicio,
        'idProducto': idProducto,
        'monto': monto,
        if (telefono != null && telefono!.isNotEmpty) 'telefono': telefono,
        if (referencia != null && referencia!.isNotEmpty) 'referencia': referencia,
        if (preAuthToken != null) 'preAuthToken': preAuthToken,
        if (codigoOtp != null) 'codigoOtp': codigoOtp,
        'confirmadoBiometrico': confirmadoBiometrico,
      };
}
