// import 'dart:convert';
// import 'package:flutter_secure_storage/flutter_secure_storage.dart';

// import '../domain/user_models.dart';

// /// Wraps flutter_secure_storage with typed read/write for exactly what
// /// the app needs to persist across restarts: the JWT, the current user,
// /// which building is "active", and that building's cached role (tier +
// /// role_name from GET /building/{id}/my-role).
// ///
// /// This class does ONLY storage — no HTTP calls, no business logic.
// /// api_client.dart reads the token from here; auth_provider.dart is what
// /// decides *when* to write/clear it.
// class JwtStorage {
//   JwtStorage({FlutterSecureStorage? storage})
//       : _storage = storage ?? const FlutterSecureStorage();

//   final FlutterSecureStorage _storage;

//   static const _tokenKey = 'auth_token';
//   static const _tokenTypeKey = 'auth_token_type';
//   static const _userKey = 'auth_user';
//   static const _activeBuildingIdKey = 'active_building_id';
//   static const _roleKey = 'active_building_role';

//   // ---- Token ----

//   Future<void> saveToken(AuthToken token) async {
//     await _storage.write(key: _tokenKey, value: token.accessToken);
//     await _storage.write(key: _tokenTypeKey, value: token.tokenType);
//   }

//   Future<AuthToken?> getToken() async {
//     final accessToken = await _storage.read(key: _tokenKey);
//     final tokenType = await _storage.read(key: _tokenTypeKey);
//     if (accessToken == null || tokenType == null) return null;
//     return AuthToken(accessToken: accessToken, tokenType: tokenType);
//   }

//   // ---- User ----

//   Future<void> saveUser(User user) async {
//     await _storage.write(key: _userKey, value: jsonEncode(user.toJson()));
//   }

//   Future<User?> getUser() async {
//     final raw = await _storage.read(key: _userKey);
//     if (raw == null) return null;
//     return User.fromJson(jsonDecode(raw) as Map<String, dynamic>);
//   }

//   // ---- Active building ----

//   Future<void> saveActiveBuildingId(int buildingId) async {
//     await _storage.write(
//       key: _activeBuildingIdKey,
//       value: buildingId.toString(),
//     );
//   }

//   Future<int?> getActiveBuildingId() async {
//     final raw = await _storage.read(key: _activeBuildingIdKey);
//     if (raw == null) return null;
//     return int.tryParse(raw);
//   }

//   // ---- Cached role for the active building ----

//   Future<void> saveRole(UserRole role) async {
//     await _storage.write(
//       key: _roleKey,
//       value: jsonEncode({'tier': role.tier, 'role_name': role.roleName}),
//     );
//   }

//   Future<UserRole?> getRole() async {
//     final raw = await _storage.read(key: _roleKey);
//     if (raw == null) return null;
//     return UserRole.fromJson(jsonDecode(raw) as Map<String, dynamic>);
//   }

//   // ---- Full session write/clear (used after login/onboarding and logout) ----

//   Future<void> saveSession({
//     required AuthToken token,
//     required User user,
//     int? activeBuildingId,
//     UserRole? role,
//   }) async {
//     await saveToken(token);
//     await saveUser(user);
//     if (activeBuildingId != null) {
//       await saveActiveBuildingId(activeBuildingId);
//     }
//     if (role != null) {
//       await saveRole(role);
//     }
//   }

//   /// Clears everything — called on logout.
//   Future<void> clearAll() async {
//     await _storage.delete(key: _tokenKey);
//     await _storage.delete(key: _tokenTypeKey);
//     await _storage.delete(key: _userKey);
//     await _storage.delete(key: _activeBuildingIdKey);
//     await _storage.delete(key: _roleKey);
//   }

//   /// Clears only the building/role context — used if you ever support
//   /// switching active building without a full logout.
//   Future<void> clearActiveBuilding() async {
//     await _storage.delete(key: _activeBuildingIdKey);
//     await _storage.delete(key: _roleKey);
//   }
// }




import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/foundation.dart';
import '../domain/user_models.dart';

/// Wraps flutter_secure_storage with typed read/write for exactly what
/// the app needs to persist across restarts: the JWT, the current user,
/// which building is "active", and that building's cached role (tier +
/// role_name from GET /building/{id}/my-role).
///
/// This class does ONLY storage — no HTTP calls, no business logic.
/// api_client.dart reads the token from here; auth_provider.dart is what
/// decides *when* to write/clear it.
class JwtStorage {
  JwtStorage({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _tokenKey = 'auth_token';
  static const _tokenTypeKey = 'auth_token_type';
  static const _userKey = 'auth_user';
  static const _activeBuildingIdKey = 'active_building_id';
  static const _roleKey = 'active_building_role';

  // ---- Token ----

  Future<void> saveToken(AuthToken token) async {
  debugPrint('STORAGE: saveToken start');
  await _storage.write(key: _tokenKey, value: token.accessToken);
  debugPrint('STORAGE: accessToken written');
  await _storage.write(key: _tokenTypeKey, value: token.tokenType);
  debugPrint('STORAGE: tokenType written');
}

  Future<AuthToken?> getToken() async {
    final accessToken = await _storage.read(key: _tokenKey);
    final tokenType = await _storage.read(key: _tokenTypeKey);
    if (accessToken == null || tokenType == null) return null;
    return AuthToken(accessToken: accessToken, tokenType: tokenType);
  }

  // ---- User ----

  Future<void> saveUser(User user) async {
    await _storage.write(key: _userKey, value: jsonEncode(user.toJson()));
  }

  Future<User?> getUser() async {
    final raw = await _storage.read(key: _userKey);
    if (raw == null) return null;
    return User.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  // ---- Active building ----

  Future<void> saveActiveBuildingId(int buildingId) async {
    await _storage.write(
      key: _activeBuildingIdKey,
      value: buildingId.toString(),
    );
  }

  Future<int?> getActiveBuildingId() async {
    final raw = await _storage.read(key: _activeBuildingIdKey);
    if (raw == null) return null;
    return int.tryParse(raw);
  }

  // ---- Cached role for the active building ----

  Future<void> saveRole(UserRole role) async {
    await _storage.write(
      key: _roleKey,
      value: jsonEncode({'tier': role.tier, 'role_name': role.roleName}),
    );
  }

  Future<UserRole?> getRole() async {
    final raw = await _storage.read(key: _roleKey);
    if (raw == null) return null;
    return UserRole.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  // ---- Full session write/clear (used after login/onboarding and logout) ----

  Future<void> saveSession({
    required AuthToken token,
    required User user,
    int? activeBuildingId,
    UserRole? role,
  }) async {
    await saveToken(token);
    await saveUser(user);
    if (activeBuildingId != null) {
      await saveActiveBuildingId(activeBuildingId);
    }
    if (role != null) {
      await saveRole(role);
    }
  }

  /// Clears everything — called on logout.
  Future<void> clearAll() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _tokenTypeKey);
    await _storage.delete(key: _userKey);
    await _storage.delete(key: _activeBuildingIdKey);
    await _storage.delete(key: _roleKey);
  }

  /// Clears only the building/role context — used if you ever support
  /// switching active building without a full logout.
  Future<void> clearActiveBuilding() async {
    await _storage.delete(key: _activeBuildingIdKey);
    await _storage.delete(key: _roleKey);
  }
}