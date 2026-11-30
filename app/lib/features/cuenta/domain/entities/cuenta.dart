class Cuenta {
  final String numeroCuenta;
  final double saldo;
  final String estatus;

  const Cuenta({required this.numeroCuenta, required this.saldo, required this.estatus});

  bool get activa => estatus == 'ACTIVA';
}
