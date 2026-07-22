import '../../auth/domain/user_models.dart' show UserRole;
import '../../../core/network/api_client.dart';

/// Response shape from POST /building/create — note this is intentionally
/// NOT the full building record (no address/city/country echoed back per
/// api.md), just id/type/name.
class Building {
  final int id;
  final String type; // 'home' | 'office'
  final String name;

  const Building({required this.id, required this.type, required this.name});

  factory Building.fromJson(Map<String, dynamic> json) => Building(
        id: json['id'] as int,
        type: json['type'] as String,
        name: json['name'] as String,
      );
}

/// Response shape from POST /building/join (a Member row, per api.md).
class Membership {
  final int id;
  final int buildingId;
  final int userId;
  final int roleId;
  final bool isActive;

  const Membership({
    required this.id,
    required this.buildingId,
    required this.userId,
    required this.roleId,
    required this.isActive,
  });

  factory Membership.fromJson(Map<String, dynamic> json) => Membership(
        id: json['id'] as int,
        buildingId: json['building_id'] as int,
        userId: json['user_id'] as int,
        roleId: json['role_id'] as int,
        isActive: json['is_active'] as bool,
      );
}

class BuildingApi {
  BuildingApi(this._client);

  final ApiClient _client;

  Future<Building> createBuilding({
    required String type, // 'home' | 'office'
    required String name,
    required String address,
    required String city,
    required String country,
  }) async {
    final json = await _client.post(
      '/building/create',
      data: {
        'type': type,
        'name': name,
        'address': address,
        'city': city,
        'country': country,
      },
    );
    return Building.fromJson(json);
  }

  Future<Membership> joinBuilding(String inviteCode) async {
    final json = await _client.post(
      '/building/join',
      data: {'invite_code': inviteCode},
    );
    return Membership.fromJson(json);
  }

  /// GET /building/{building_id}/my-role
  /// (Moved here from auth_service.dart now that this file exists —
  /// it's a building-domain endpoint, not an auth one.)
  Future<UserRole> fetchMyRole(int buildingId) async {
    final json = await _client.get('/building/$buildingId/my-role');
    return UserRole.fromJson(json);
  }
}