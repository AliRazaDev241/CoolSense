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

    return AuthResult.fromJson(json);
  }
  //new mwthod for google sign in 
Future<AuthResult> googleSignIn({
    required String idToken,
  }) async {
    final json = await _client.post(
      '/auth/google',
      data: {
        'id_token': idToken,
      },
    );

    return AuthResult.fromJson(json);
  }

  Future<MeResponse> getMe() async {
    final json = await _client.get('/auth/me');
    return MeResponse.fromJson(json);
  }


  // -----------------------------
  // Forgot Password
  // -----------------------------

  Future<void> forgotPassword({
    required String email,
  }) async {
    await _client.post(
      '/auth/forgot-password',
      data: {
        'email': email,
      },
    );
  }


  // -----------------------------
  // Reset Password
  // -----------------------------

  Future<void> resetPassword({
    required String token,
    required String newPassword,
  }) async {
    await _client.post(
      '/auth/reset-password',
      data: {
        'token': token,
        'new_password': newPassword,
      },
    );
  }
  Future<User> updateUsername({required String username}) async {
  final json = await _client.patch(
    '/auth/username',
    data: {'username': username},
  );
  return User.fromJson(json);
}

Future<void> updatePassword({
  required String currentPassword,
  required String newPassword,
  required String confirmPassword,
}) async {
  await _client.patch(
    '/auth/password',
    data: {
      'current_password': currentPassword,
      'new_password': newPassword,
      'confirm_password': confirmPassword,
    },
  );
}
}


