import '../domain/floor.dart';
import '../domain/floor_with_metrics.dart';
import 'floor_api.dart';

/// Orchestrates FloorApi for floor_screen.dart — same shape as
/// dashboard_service.dart's loadFloorsWithAcs.
class FloorService {
  FloorService(this._floorApi);

  final FloorApi _floorApi;

  Future<List<FloorWithMetrics>> loadFloorsWithMetrics(
    int buildingId, {
    String? search,
  }) async {
    final floors = await _floorApi.listFloors(buildingId, search: search);
    final metricsList = await Future.wait(
      floors.map((f) => _floorApi.fetchMetrics(f.id)),
    );
    return [
      for (var i = 0; i < floors.length; i++)
        FloorWithMetrics(floor: floors[i], metrics: metricsList[i]),
    ];
  }

  Future<Floor> createFloor({
    required int buildingId,
    required String floorName,
  }) =>
      _floorApi.createFloor(buildingId: buildingId, floorName: floorName);

  Future<void> deleteFloor(int floorId) => _floorApi.deleteFloor(floorId);
}