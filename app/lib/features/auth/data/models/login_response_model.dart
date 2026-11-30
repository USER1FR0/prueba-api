import 'dart:convert';

import '../../domain/entities/sesion.dart';

class LoginResponseModel {
  static Sesion fromJson(Map<String, dynamic> json) {
    final token = json['token'] as String;
    return Sesion(
      correo: json['correo'] as String,
      token: token,
      expiraEnSegundos: (json['expiraEnSegundos'] as num?)?.toInt() ?? 0,
      rol: _rolDeToken(token) ?? 'CLIENTE',
    );
  }

  /// Lee el claim "rol" del payload del JWT (sin verificar firma; solo para la UI).
  static String? _rolDeToken(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;
      var payload = parts[1].replaceAll('-', '+').replaceAll('_', '/');
      switch (payload.length % 4) {
        case 2:
          payload += '==';
          break;
        case 3:
          payload += '=';
          break;
      }
      final map = json.decode(utf8.decode(base64.decode(payload))) as Map<String, dynamic>;
      return map['rol'] as String?;
    } catch (_) {
      return null;
    }
  }
}
