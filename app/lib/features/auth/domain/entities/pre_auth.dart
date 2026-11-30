/// Resultado del paso 1 del login: credenciales validas.
/// modo = 'TOTP' (ya enrolado, pedir codigo) o 'ENROLAR' (mostrar QR la primera vez).
class PreAuth {
  final String preAuthToken;
  final String mensaje;
  final DateTime? expiraEn;
  final String modo;
  final String? qr;          // data URI PNG (solo ENROLAR)
  final String? otpauthUri;  // otpauth:// (solo ENROLAR)

  const PreAuth({
    required this.preAuthToken,
    required this.mensaje,
    this.expiraEn,
    this.modo = 'TOTP',
    this.qr,
    this.otpauthUri,
  });

  bool get enrolar => modo == 'ENROLAR';
}
