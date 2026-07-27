// import 'dart:convert';

// import 'package:dio/dio.dart';

// import '../constants/constants.dart';
// import '../../features/auth/data/jwt_storage.dart' show JwtStorage; // adjust if jwt_storage.dart moves

// /// Uniform error shape for the whole app. Every feature's data layer
// /// should catch DioException and rethrow as this — UI code should never
// /// need to know Dio exists.
// class ApiException implements Exception {
//   ApiException({required this.statusCode, required this.message});

//   final int? statusCode;
//   final String message;

//   bool get isUnauthorized => statusCode == 401;
//   bool get isForbidden => statusCode == 403;
//   bool get isNotFound => statusCode == 404;
//   bool get isValidationError => statusCode == 422;

//   @override
//   String toString() => 'ApiException($statusCode): $message';
// }

// /// Thin wrapper around Dio: base URL/timeouts from ApiConstants, JWT
// /// auto-attached from JwtStorage on every request, and a single place
// /// (`onUnauthorized`) for reacting to token expiry app-wide (e.g.
// /// auth_provider registers a callback here to force logout + redirect
// /// to login when any request comes back 401).
// class ApiClient {
//   ApiClient({JwtStorage? jwtStorage})
//       : _jwtStorage = jwtStorage ?? JwtStorage(),
//         _dio = Dio(
//           BaseOptions(
//             baseUrl: ApiConstants.baseUrl,
//             connectTimeout: ApiConstants.connectTimeout,
//             receiveTimeout: ApiConstants.receiveTimeout,
//             headers: {'Content-Type': 'application/json'},
//           ),
//         ) {
//     _dio.interceptors.add(
//       InterceptorsWrapper(
//         onRequest: (options, handler) async {
//           final token = await _jwtStorage.getToken();
//           if (token != null) {
//             options.headers[ApiConstants.authTokenHeader] = token.bearerHeader;
//           }
//           handler.next(options);
//         },
//         onError: (error, handler) {
//           if (error.response?.statusCode == 401) {
//             onUnauthorized?.call();
//           }
//           handler.next(error);
//         },
//       ),
//     );
//   }

//   final Dio _dio;
//   final JwtStorage _jwtStorage;

//   /// Set by auth_provider at app startup: `apiClient.onUnauthorized = () => authProvider.logout();`
//   void Function()? onUnauthorized;

//   /// In-flight request de-duplication. Keyed by method+path+body, so a
//   /// double/triple tap on any button (delete, create, toggle, whatever)
//   /// that fires the *same* call while it's still pending re-attaches to
//   /// the original Future instead of firing a second real HTTP request.
//   /// This is app-wide by construction — every data-layer call goes
//   /// through get/post/patch/delete below, so no per-screen "am I
//   /// already saving" flag is needed to prevent duplicate calls.
//   ///
//   /// Note: this only collapses calls that are *identical* and still
//   /// in-flight. It does not prevent a second, distinct call after the
//   /// first one has already finished (e.g. two genuinely separate
//   /// deletes) — screens should still disable a button while its own
//   /// action is pending for good UX, but correctness no longer depends on it.
//   final Map<String, Future<Map<String, dynamic>>> _inFlight = {};

//   Future<Map<String, dynamic>> get(
//     String path, {
//     Map<String, dynamic>? queryParameters,
//   }) =>
//       _dedupe('GET', path, queryParameters, () => _dio.get(path, queryParameters: queryParameters));

//   Future<Map<String, dynamic>> post(String path, {Object? data}) =>
//       _dedupe('POST', path, data, () => _dio.post(path, data: data));

//   Future<Map<String, dynamic>> patch(String path, {Object? data}) =>
//       _dedupe('PATCH', path, data, () => _dio.patch(path, data: data));

//   Future<Map<String, dynamic>> delete(String path, {Object? data}) =>
//       _dedupe('DELETE', path, data, () => _dio.delete(path, data: data));

//   Future<Map<String, dynamic>> _dedupe(
//     String method,
//     String path,
//     Object? body,
//     Future<Response> Function() call,
//   ) {
//     final key = '$method $path #${_safeEncode(body)}';

//     final existing = _inFlight[key];
//     if (existing != null) return existing;

//     final future = _request(call).whenComplete(() => _inFlight.remove(key));
//     _inFlight[key] = future;
//     return future;
//   }

//   String _safeEncode(Object? body) {
//     if (body == null) return '';
//     try {
//       return jsonEncode(body);
//     } catch (_) {
//       // Fallback for anything non-JSON-encodable — still gives a stable
//       // per-call key via toString(), just less precise.
//       return body.toString();
//     }
//   }

//   Future<Map<String, dynamic>> _request(
//     Future<Response> Function() call,
//   ) async {
//     try {
//       final response = await call();
//       final data = response.data;
//       if (data is Map<String, dynamic>) return data;
//       // Some endpoints may return a bare list or null; wrap so callers
//       // always deal with one shape and unwrap explicitly where needed.
//       return {'data': data};
//     } on DioException catch (e) {
//       throw ApiException(
//         statusCode: e.response?.statusCode,
//         message: _extractMessage(e),
//       );
//     }
//   }

//   String _extractMessage(DioException e) {
//     final data = e.response?.data;
//     if (data is Map && data['detail'] != null) {
//       return data['detail'].toString();
//     }
//     return e.message ?? 'Network error';
//   }
// }




import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';

import '../constants/constants.dart';
import '../../features/auth/data/jwt_storage.dart' show JwtStorage; // adjust if jwt_storage.dart moves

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
        debugPrint('INTERCEPTOR: onRequest start for ${options.path}');
        final token = await _jwtStorage.getToken();
        debugPrint('INTERCEPTOR: got token = $token');
        if (token != null) {
          options.headers[ApiConstants.authTokenHeader] = token.bearerHeader;
        }
        debugPrint('INTERCEPTOR: calling handler.next');
        handler.next(options);
        debugPrint('INTERCEPTOR: handler.next returned');
      },
      onError: (error, handler) {
        debugPrint('INTERCEPTOR: onError fired: ${error.message}');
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

  /// In-flight request de-duplication. Keyed by method+path+body, so a
  /// double/triple tap on any button (delete, create, toggle, whatever)
  /// that fires the *same* call while it's still pending re-attaches to
  /// the original Future instead of firing a second real HTTP request.
  /// This is app-wide by construction — every data-layer call goes
  /// through get/post/patch/delete below, so no per-screen "am I
  /// already saving" flag is needed to prevent duplicate calls.
  ///
  /// Note: this only collapses calls that are *identical* and still
  /// in-flight. It does not prevent a second, distinct call after the
  /// first one has already finished (e.g. two genuinely separate
  /// deletes) — screens should still disable a button while its own
  /// action is pending for good UX, but correctness no longer depends on it.
  final Map<String, Future<Map<String, dynamic>>> _inFlight = {};

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) =>
      _dedupe('GET', path, queryParameters, () => _dio.get(path, queryParameters: queryParameters));

  Future<Map<String, dynamic>> post(String path, {Object? data}) =>
      _dedupe('POST', path, data, () => _dio.post(path, data: data));

  Future<Map<String, dynamic>> patch(String path, {Object? data}) =>
      _dedupe('PATCH', path, data, () => _dio.patch(path, data: data));

  Future<Map<String, dynamic>> delete(String path, {Object? data}) =>
      _dedupe('DELETE', path, data, () => _dio.delete(path, data: data));

  Future<Map<String, dynamic>> _dedupe(
    String method,
    String path,
    Object? body,
    Future<Response> Function() call,
  ) {
    final key = '$method $path #${_safeEncode(body)}';

    final existing = _inFlight[key];
    if (existing != null) return existing;

    final future = _request(call).whenComplete(() => _inFlight.remove(key));
    _inFlight[key] = future;
    return future;
  }

  String _safeEncode(Object? body) {
    if (body == null) return '';
    try {
      return jsonEncode(body);
    } catch (_) {
      // Fallback for anything non-JSON-encodable — still gives a stable
      // per-call key via toString(), just less precise.
      return body.toString();
    }
  }

  Future<Map<String, dynamic>> _request(
  Future<Response> Function() call,
) async {
  debugPrint('REQUEST: about to call Dio');
  try {
    final response = await call();
    debugPrint('REQUEST: Dio call returned, status=${response.statusCode}');
    final data = response.data;
    if (data is Map<String, dynamic>) return data;
    return {'data': data};
  } on DioException catch (e) {
    debugPrint('REQUEST: DioException caught: ${e.message}');
    throw ApiException(
      statusCode: e.response?.statusCode,
      message: _extractMessage(e),
    );
  }
}

  String _extractMessage(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['detail'] != null) {
      return data['detail'].toString();
    }
    return e.message ?? 'Network error';
  }
}




