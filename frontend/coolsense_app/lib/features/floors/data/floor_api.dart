import '../../../core/network/api_client.dart';
import '../domain/floor.dart';

/// Thin wrapper over the Floor Management endpoints. All four are live
/// on the backend now (list w/ search, metrics, create, delete).
class FloorApi {
  FloorApi(this._client);

  final ApiClient _client;

  Future<List<Floor>> listFloors(int buildingId, {String? search}) async {
    final json = await _client.get(
      '/floor/$buildingId',
      queryParameters: (search != null && search.isNotEmpty)
          ? {'search': search}
          : null,
    );
    // Bare array wrapped as {'data': [...]} by ApiClient._request.
    final list = json['data'] as List;
    return list
        .map((e) => Floor.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<FloorMetrics> fetchMetrics(int floorId) async {
    final json = await _client.get('/floor/$floorId/metrics');
    return FloorMetrics.fromJson(json);
  }

  Future<Floor> createFloor({
    required int buildingId,
    required String floorName,
  }) async {
    final json = await _client.post(
      '/floor',
      data: {'building_id': buildingId, 'floor_name': floorName},
    );
    return Floor.fromJson(json);
  }

  /// 204 No Content — ApiClient.delete still returns a Map, just ignore it.
  Future<void> deleteFloor(int floorId) async {
    await _client.delete('/floor/$floorId');
  }
}