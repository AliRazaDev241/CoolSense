/// Core User entity and the token/role wrappers that come bundled with it
/// from the auth endpoints. Per-building role (tier + role_name) is
/// deliberately NOT a field on User — role is per-building membership,
/// not a user-level attribute (matches the backend's Member/Role design).
/// It's fetched separately via GET /building/{id}/my-role and held by
/// whatever manages the active building session (auth_provider, later).

class User {
  final int id;
  final String username;
  final bool onboardingCompleted;
  final int? buildingId;

  const User({
    required this.id,
    required this.username,
    required this.onboardingCompleted,
    this.buildingId,
  });

  factory User.fromJson(Map<String, dynamic> json) => User(
        id: json['id'] as int,
        username: json['username'] as String,
        onboardingCompleted: json['onboarding_completed'] as bool,
        buildingId: json['building_id'] as int?,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'username': username,
        'onboarding_completed': onboardingCompleted,
        'building_id': buildingId,
      };

  User copyWith({
    int? id,
    String? username,
    bool? onboardingCompleted,
    int? buildingId,
  }) =>
      User(
        id: id ?? this.id,
        username: username ?? this.username,
        onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
        buildingId: buildingId ?? this.buildingId,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is User &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          username == other.username &&
          onboardingCompleted == other.onboardingCompleted &&
          buildingId == other.buildingId;

  @override
  int get hashCode =>
      Object.hash(id, username, onboardingCompleted, buildingId);
}


/// Wraps the `token` object from /auth/register and /auth/login.
class AuthToken {
  final String accessToken;
  final String tokenType;

  const AuthToken({required this.accessToken, required this.tokenType});

  factory AuthToken.fromJson(Map<String, dynamic> json) => AuthToken(
        accessToken: json['access_token'] as String,
        tokenType: json['token_type'] as String,
      );

  Map<String, dynamic> toJson() => {
        'access_token': accessToken,
        'token_type': tokenType,
      };

  /// Ready-to-use header value, e.g. "Bearer eyJ...".
  String get bearerHeader => '$tokenType $accessToken'
      .replaceFirst('bearer', 'Bearer'); // backend sends lowercase 'bearer'
}

/// Combined shape returned by both /auth/register and /auth/login:
/// { "token": {...}, "user": {...} }
class AuthResult {
  final AuthToken token;
  final User user;

  const AuthResult({required this.token, required this.user});

  factory AuthResult.fromJson(Map<String, dynamic> json) => AuthResult(
        token: AuthToken.fromJson(json['token'] as Map<String, dynamic>),
        user: User.fromJson(json['user'] as Map<String, dynamic>),
      );
}

/// Wraps GET /building/{building_id}/my-role. Kept alongside User since
/// it's the other half of "who is this person" the frontend needs right
/// after login/onboarding — but note it's per-building, not per-user.
class UserRole {
  final String tier; // "admin" | "technician" | "manager" | "member"
  final String roleName; // "homeowner" | "officemanager" | "employee" | "familymember" | ...

  const UserRole({required this.tier, required this.roleName});

  factory UserRole.fromJson(Map<String, dynamic> json) => UserRole(
        tier: json['tier'] as String,
        roleName: json['role_name'] as String,
      );

  bool get isManager => tier == 'manager';
  bool get isMember => tier == 'member';
}

class MeResponse {
  final int id;
  final String username;
  final String email;
  final bool onboardingCompleted;
  final String? tier;
  final String? roleName;
  final int? buildingId;

  const MeResponse({
    required this.id,
    required this.username,
    required this.email,
    required this.onboardingCompleted,
    this.tier,
    this.roleName,
    this.buildingId,
  });

  factory MeResponse.fromJson(Map<String, dynamic> json) => MeResponse(
        id: json['id'] as int,
        username: json['username'] as String,
        email: json['email'] as String,
        onboardingCompleted: json['onboarding_completed'] as bool,
        tier: json['tier'] as String?,
        roleName: json['role_name'] as String?,
        buildingId: json['building_id'] as int?,
      );
}