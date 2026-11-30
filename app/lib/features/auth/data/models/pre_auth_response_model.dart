import '../../domain/entities/pre_auth.dart';

class PreAuthResponseModel {
  static PreAuth fromJson(Map<String, dynamic> json) {
    return PreAuth(
      preAuthToken: json['preAuthToken'] as String,
      mensaje: (json['mensaje'] as String?) ?? 'Verifica tu identidad.',
      expiraEn: json['expiraEn'] != null ? DateTime.tryParse(json['expiraEn'].toString()) : null,
      modo: (json['modo'] as String?) ?? 'TOTP',
      qr: json['qr'] as String?,
      otpauthUri: json['otpauthUri'] as String?,
    );
  }
}
