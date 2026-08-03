import '../../../core/network/api_client.dart';
import '../domain/member.dart';

class MemberApi {
  MemberApi(this._client);
  final ApiClient _client;

  Future<MembersResponse> listMembers(int buildingId, {String? search}) async {
    final json = await _client.get(
      '/building/$buildingId/members',
      queryParameters: (search != null && search.isNotEmpty)
          ? {'search': search}
          : null,
    );
    return MembersResponse.fromJson(json);
  }

  Future<void> removeMember(int buildingId, int memberId) async {
    await _client.delete('/building/$buildingId/members/$memberId');
  }

  Future<InviteResult> createInvite({
    required int buildingId,
    required InviteType inviteType,
    String? email,
    int? maxUses,
    DateTime? expiresAt,
  }) async {
    final json = await _client.post(
      '/invite',
      data: {
        'building_id': buildingId,
        'invite_type': inviteType.apiValue,
        'email': email,
        'max_uses': maxUses,
        'expires_at': expiresAt?.toUtc().toIso8601String(),
      },
    );
    return InviteResult.fromJson(json);
  }

  /// Returns the building's single active invite, or null if none exists.
  /// ApiClient wraps a bare-null response body as {'data': null}, so
  /// `json['invite_code']` being absent covers that case; a 404 from the
  /// backend is treated the same way.
  Future<ActiveInvite?> getActiveInvite(int buildingId) async {
    try {
      final json = await _client.get(
        '/invite',
        queryParameters: {'building_id': buildingId},
      );
      if (json['invite_code'] == null) return null;
      return ActiveInvite.fromJson(json);
    } on ApiException catch (e) {
      if (e.isNotFound) return null;
      rethrow;
    }
  }
}
