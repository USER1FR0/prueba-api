import 'package:dio/dio.dart';

import '../config/app_config.dart';
import '../storage/token_storage.dart';
import 'api_exception.dart';

/// Capa de comunicacion: Dio configurado con baseUrl, timeouts e interceptor que
/// adjunta el Bearer. Desenvuelve el envelope {codigo, mensaje, datos} del backend
/// y traduce cualquier fallo a [ApiException].
class DioClient {
  final Dio dio;
  final TokenStorage _tokenStorage;

  /// Se invoca cuando una peticion AUTENTICADA recibe 401 (sesion desplazada o expirada).
  void Function()? onSesionExpirada;

  DioClient(this._tokenStorage)
      : dio = Dio(BaseOptions(
          baseUrl: AppConfig.baseUrl + AppConfig.apiPrefix,
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 75), // > 62s que puede tardar GestoPago
          headers: {'Content-Type': 'application/json'},
        )) {
    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await _tokenStorage.leer();
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (e, handler) {
        // 401 en una peticion que llevaba token => la sesion fue desplazada/expirada
        // (p. ej. se inicio sesion en otro dispositivo). Notificamos para cerrar sesion.
        final teniaToken = e.requestOptions.headers.containsKey('Authorization');
        if (e.response?.statusCode == 401 && teniaToken) {
          onSesionExpirada?.call();
        }
        handler.next(e);
      },
    ));
  }

  Future<dynamic> post(String path, {Object? data}) =>
      _ejecutar(() => dio.post(path, data: data));

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      _ejecutar(() => dio.get(path, queryParameters: query));

  Future<dynamic> put(String path, {Object? data}) =>
      _ejecutar(() => dio.put(path, data: data));

  Future<dynamic> patch(String path, {Object? data}) =>
      _ejecutar(() => dio.patch(path, data: data));

  Future<dynamic> _ejecutar(Future<Response> Function() peticion) async {
    try {
      final res = await peticion();
      final body = res.data;
      // El backend envuelve casi todo en {codigo, mensaje, datos}; el catalogo no.
      if (body is Map && body.containsKey('datos')) return body['datos'];
      return body;
    } on DioException catch (e) {
      throw _mapear(e);
    }
  }

  ApiException _mapear(DioException e) {
    final status = e.response?.statusCode ?? 0;
    final data = e.response?.data;
    String mensaje = 'Error de comunicacion';
    List<String> detalles = const [];

    if (data is Map) {
      mensaje = (data['mensaje'] as String?) ?? mensaje;
      final d = data['datos'];
      if (d is List) detalles = d.map((x) => x.toString()).toList();
    } else if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout) {
      mensaje = 'Tiempo de espera agotado. Intenta de nuevo.';
    } else if (e.type == DioExceptionType.connectionError) {
      mensaje = 'No se pudo conectar con el servidor.';
    }
    final legible = detalles.isNotEmpty ? detalles.first : mensaje;
    return ApiException(status, legible, detalles);
  }
}
