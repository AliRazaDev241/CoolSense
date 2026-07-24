/// features/stats/data/stats_service.dart
///
/// Orchestrates StatsApi calls for the screen. Two entry points:
///   - loadAvailableFilters: fetched once per screen visit (not per filter switch)
///   - loadStats: the 5 filter-scoped endpoints, fetched in parallel
library;

import '../domain/stats_models.dart';
import 'stats_api.dart';

class StatsService {
  StatsService(this._api);

  final StatsApi _api;

  Future<AvailableFilters> loadAvailableFilters(int buildingId) {
    return _api.getAvailableFilters(buildingId);
  }

  Future<StatsBundle> loadStats(int buildingId, StatsFilter filter) async {
    final results = await Future.wait([
      _api.getSummary(buildingId, filter),
      _api.getTrend(buildingId, filter),
      _api.getByFloor(buildingId, filter),
      _api.getByHour(buildingId, filter),
      _api.getComparison(buildingId, filter),
    ]);

    return StatsBundle(
      summary: results[0] as StatsSummary,
      trend: results[1] as List<TrendPoint>,
      byFloor: results[2] as List<FloorStat>,
      byHour: results[3] as List<HourStat>,
      comparison: results[4] as List<ComparisonPoint>,
    );
  }
}
