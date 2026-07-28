import '../../../core/network/api_client.dart';
import '../domain/analytics_models.dart';

/// Thin wrapper over ApiClient for the three admin analytics endpoints.
/// No state, no caching — AnalyticsProvider owns that.
class AnalyticsService {
  AnalyticsService(this._client);

  final ApiClient _client;

  /// GET /analytics/devices — total/online device counts + today's
  /// summed energy usage.
  Future<DeviceAnalytics> fetchDeviceAnalytics() async {
    final json = await _client.get('/analytics/devices');
    return DeviceAnalytics.fromJson(json);
  }

  /// GET /analytics/devices/weekly — last 7 days' energy breakdown +
  /// average/peak/lowest.
  Future<WeeklyEnergy> fetchWeeklyEnergy() async {
    final json = await _client.get('/analytics/devices/weekly');
    return WeeklyEnergy.fromJson(json);
  }

  /// GET /analytics/users — monthly signup counts for the current
  /// calendar year (Jan through current month) + month-over-month growth.
  Future<UserAnalytics> fetchUserAnalytics() async {
    final json = await _client.get('/analytics/users');
    return UserAnalytics.fromJson(json);
  }
}