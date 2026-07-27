// import '../../../core/network/api_client.dart';
// import '../domain/user_models.dart';

// /// Wraps the raw HTTP calls for authentication. Returns clean model
// /// objects (AuthResult, UserRole) — never raw maps — so nothing above
// /// this layer touches JSON directly.
// class AuthService {
//   AuthService(this._client);

//   final ApiClient _client;

//   Future<AuthResult> register({
//     required String username,
//     required String email,
//     required String password,
//     required String confirmPassword,
//   }) async {
//     final json = await _client.post(
//       '/auth/register',
//       data: {
//         'username': username,
//         'email': email,
//         'password': password,
//         'confirm_password': confirmPassword,
//       },
//     );
//     return AuthResult.fromJson(json);
//   }

//   Future<AuthResult> login({
//     required String email,
//     required String password,
//   }) async {
//     final json = await _client.post(
//       '/auth/login',
//       data: {
//         'email': email,
//         'password': password,
//       },
//     );
//     return AuthResult.fromJson(json);
//   }
  
//   Future<MeResponse> getMe() async {
//     final json = await _client.get('/auth/me');
//     return MeResponse.fromJson(json);
//   }
// }


import '../../../core/network/api_client.dart';
import '../domain/user_models.dart';
import 'package:flutter/foundation.dart';

/// Wraps the raw HTTP calls for authentication. Returns clean model
/// objects (AuthResult, UserRole) — never raw maps — so nothing above
/// this layer touches JSON directly.
class AuthService {
  AuthService(this._client);

  final ApiClient _client;

  Future<AuthResult> register({
    required String username,
    required String email,
    required String password,
    required String confirmPassword,
  }) async {
    final json = await _client.post(
      '/auth/register',
      data: {
        'username': username,
        'email': email,
        'password': password,
        'confirm_password': confirmPassword,
      },
    );
    return AuthResult.fromJson(json);
  }

  Future<AuthResult> login({
  required String email,
  required String password,
}) async {
  final json = await _client.post(
    '/auth/login',
    data: {
      'email': email,
      'password': password,
    },
  );
  debugPrint('AUTH_SERVICE: got json, parsing...');
  final result = AuthResult.fromJson(json);
  debugPrint('AUTH_SERVICE: parsed successfully');
  return result;
}
  
  Future<MeResponse> getMe() async {
    final json = await _client.get('/auth/me');
    return MeResponse.fromJson(json);
  }
}