import 'package:flutter/foundation.dart' show kIsWeb;

/// Entorno de ejecucion. Cambia a [Entorno.prod] al desplegar.
enum Entorno { dev, prod }

/// Configuracion central de la app. Un solo lugar para la URL del backend.
class AppConfig {
  const AppConfig._();

  static const Entorno entorno = Entorno.dev;

  /// URL del backend desplegado (Render). Ajustala cuando lo tengas.
  static const String _prodBaseUrl = 'https://TU-BACKEND.onrender.com';

  /// Override por build: flutter build web --dart-define=API_BASE=https://mi-backend.onrender.com
  static const String _apiBaseDefine = String.fromEnvironment('API_BASE', defaultValue: '');

  static String get baseUrl {
    if (_apiBaseDefine.isNotEmpty) return _apiBaseDefine;
    switch (entorno) {
      case Entorno.prod:
        return _prodBaseUrl;
      case Entorno.dev:
        // Web -> localhost. Emulador Android -> 10.0.2.2 (alias del host).
        // En dispositivo fisico, reemplaza por la IP LAN de tu PC (ej. http://192.168.1.10:8081).
        return kIsWeb ? 'http://localhost:8081' : 'http://10.0.2.2:8081';
    }
  }

  static const String apiPrefix = '/api/v1';

  /// URL (proxy del backend) de la imagen de un servicio GestoPago.
  static String imagenServicio(int idServicio) => '$baseUrl/productos/imagen/$idServicio';
}
