import '../../../core/network/api_client.dart';
import '../domain/group.dart';

/// Wraps POST/GET/DELETE /group/* endpoints.
class GroupApi {
  GroupApi(this._client);

  final ApiClient _client;

  Future<List<AcGroup>> listGroups(int buildingId) async {
    final json = await _client.get('/group/$buildingId');
    final list = json['data'] as List;
    return list.map((e) => AcGroup.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<AcGroup> createGroup({
    required String groupName,
    required int buildingId,
    required List<int> acIds,
  }) async {
    final json = await _client.post(
      '/group/create',
      data: {
        'group_name': groupName,
        'building_id': buildingId,
        'ac_ids': acIds,
      },
    );
    return AcGroup.fromJson(json);
  }

  /// 204 No Content — ApiClient.delete still returns a Map, just ignore it.
  Future<void> deleteGroup(int groupId) async {
    await _client.delete('/group/$groupId');
  }
}