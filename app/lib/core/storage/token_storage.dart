import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Guarda el JWT de forma segura (Keychain/Keystore en movil, almacenamiento
/// del navegador en web). El token nunca se escribe en texto plano ni en logs.
class TokenStorage {
  static const _kToken = 'auth_token';
  final FlutterSecureStorage _storage;

  TokenStorage([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  Future<void> guardar(String token) => _storage.write(key: _kToken, value: token);
  Future<String?> leer() => _storage.read(key: _kToken);
  Future<void> borrar() => _storage.delete(key: _kToken);
}
