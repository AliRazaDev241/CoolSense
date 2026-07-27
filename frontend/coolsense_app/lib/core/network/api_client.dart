import 'package:dio/dio.dart';

import '../constants/constants.dart';
import '../../features/auth/data/jwt_storage.dart'
    show JwtStorage; // adjust if jwt_storage.dart moves

/// Uniform error shape for the whole app. Every feature's data layer
/// should catch DioException and rethrow as this — UI code should never
/// need to know Dio exists.
class ApiException implements Exception {
  ApiException({required this.statusCode, required this.message});

  final int? statusCode;
  final String message;

  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isNotFound => statusCode == 404;
  bool get isValidationError => statusCode == 422;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// Thin wrapper around Dio: base URL/timeouts from ApiConstants, JWT
/// auto-attached from JwtStorage on every request, and a single place
/// (`onUnauthorized`) for reacting to token expiry app-wide (e.g.
/// auth_provider registers a callback here to force logout + redirect
/// to login when any request comes back 401).
class ApiClient {
  ApiClient({JwtStorage? jwtStorage})
    : _jwtStorage = jwtStorage ?? JwtStorage(),
      _dio = Dio(
        BaseOptions(
          baseUrl: ApiConstants.baseUrl,
          connectTimeout: ApiConstants.connectTimeout,
          receiveTimeout: ApiConstants.receiveTimeout,
          headers: {'Content-Type': 'application/json'},
        ),
      ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          try {
            final token = await _jwtStorage.getToken();
            if (token != null) {
              options.headers[ApiConstants.authTokenHeader] =
                  token.bearerHeader;
            }
          } catch (_) {
            // Ignore storage read failures for unauthenticated requests
          }
          handler.next(options);
        },
        onError: (error, handler) {
          if (error.response?.statusCode == 401) {
            onUnauthorized?.call();
          }
          handler.next(error);
        },
      ),
    );
  }

  final Dio _dio;
  final JwtStorage _jwtStorage;

  /// Set by auth_provider at app startup: `apiClient.onUnauthorized = () => authProvider.logout();`
  void Function()? onUnauthorized;

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) => _request(() => _dio.get(path, queryParameters: queryParameters));

  Future<Map<String, dynamic>> post(String path, {Object? data}) =>
      _request(() => _dio.post(path, data: data));

  Future<Map<String, dynamic>> patch(String path, {Object? data}) =>
      _request(() => _dio.patch(path, data: data));

  Future<Map<String, dynamic>> delete(String path, {Object? data}) =>
      _request(() => _dio.delete(path, data: data));

  Future<Map<String, dynamic>> _request(
    Future<Response> Function() call,
  ) async {
    try {
      final response = await call();
      final data = response.data;
      if (data is Map<String, dynamic>) return data;
      // Some endpoints may return a bare list or null; wrap so callers
      // always deal with one shape and unwrap explicitly where needed.
      return {'data': data};
    } on DioException catch (e) {
      throw ApiException(
        statusCode: e.response?.statusCode,
        message: _extractMessage(e),
      );
    }
  }

  String _extractMessage(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['detail'] != null) {
      final detail = data['detail'];
      if (detail is List) {
        final messages = detail
            .whereType<Map>()
            .map((item) => item['msg']?.toString())
            .whereType<String>()
            .toList();
        if (messages.isNotEmpty) {
          return messages.join(', ');
        }
      }
      return detail.toString();
    }
    return e.message ?? 'Network error';
  }
}
