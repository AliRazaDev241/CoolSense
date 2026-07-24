/// features/stats/data/stats_api.dart
///
/// Thin wrapper over the 6 /stats/* endpoints. All require the caller to be
/// a Manager of the building (api.md: "Tier: Manager only").
///
/// ASSUMPTION (I don't have api_client.dart's exact signature): this
/// assumes `ApiClient` exposes
///   Future<Map<String, dynamic>> get(String path, {Map<String, dynamic>? queryParameters})
/// returning the already-decoded JSON body. If your ApiClient's method is
/// named differently (e.g. `dio.get` directly, or returns a `Response`),
/// adjust the 6 call sites below — the parsing logic itself doesn't change.
library;

import '../../../core/network/api_client.dart';
import '../domain/stats_models.dart';

class StatsApi {
  StatsApi(this._client);

  final ApiClient _client;

  Future<AvailableFilters> getAvailableFilters(int buildingId) async {
    final json = await _client.get(
      '/stats/available-filters',
      queryParameters: {'building_id': buildingId},
    );
    return AvailableFilters.fromJson(json);
  }

  Future<StatsSummary> getSummary(int buildingId, StatsFilter filter) async {
    final json = await _client.get(
      '/stats/summary',
      queryParameters: {'building_id': buildingId, 'filter': filter.apiValue},
    );
    return StatsSummary.fromJson(json);
  }

  Future<List<TrendPoint>> getTrend(int buildingId, StatsFilter filter) async {
    final json = await _client.get(
      '/stats/trend',
      queryParameters: {'building_id': buildingId, 'filter': filter.apiValue},
    );
    final points = (json['points'] as List).cast<Map<String, dynamic>>();
    return points.map(TrendPoint.fromJson).toList();
  }

  Future<List<FloorStat>> getByFloor(int buildingId, StatsFilter filter) async {
    final json = await _client.get(
      '/stats/by-floor',
      queryParameters: {'building_id': buildingId, 'filter': filter.apiValue},
    );
    final floors = (json['floors'] as Map<String, dynamic>);
    return floors.entries
        .map((e) => FloorStat.fromEntry(e.key, e.value as Map<String, dynamic>))
        .toList();
  }

  Future<List<HourStat>> getByHour(int buildingId, StatsFilter filter) async {
    final json = await _client.get(
      '/stats/by-hour',
      queryParameters: {'building_id': buildingId, 'filter': filter.apiValue},
    );
    final hours = (json['hours'] as List).cast<Map<String, dynamic>>();
    return hours.map(HourStat.fromJson).toList();
  }

  Future<List<ComparisonPoint>> getComparison(
    int buildingId,
    StatsFilter filter,
  ) async {
    final json = await _client.get(
      '/stats/comparison',
      queryParameters: {'building_id': buildingId, 'filter': filter.apiValue},
    );
    final comparisons = (json['comparisons'] as List)
        .cast<Map<String, dynamic>>();
    return comparisons.map(ComparisonPoint.fromJson).toList();
  }

  // TODO(backend): no endpoint exists yet for a "Top Consumers" per-AC
  // power ranking. The mockup's Top Consumers card has no method here —
  // stats_screen.dart hides that section entirely until this is added.
}
