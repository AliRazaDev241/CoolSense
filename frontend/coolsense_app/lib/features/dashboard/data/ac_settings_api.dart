import '../../../core/network/api_client.dart';
import '../domain/ac_settings.dart';
import '../domain/sensor_readings.dart';

/// Wraps GET /ACsettings/bulk (query-param ac_ids, NOT a body),
/// PATCH /ACsettings/bulk, and GET /sensor_readings.
class AcSettingsApi {
  AcSettingsApi(this._client);

  final ApiClient _client;

  Future<AcSettings> fetchSettings(List<int> acIds) async {
    final json = await _client.get(
      '/ACsettings/bulk',
      queryParameters: {'ac_ids': acIds},
    );
    return AcSettings.fromJson(json);
  }

  Future<void> updateSettings(AcSettingsUpdate update) async {
    await _client.patch('/ACsettings/bulk', data: update.toJson());
  }

  Future<SensorReadings> fetchSensorReadings(List<int> acIds) async {
    final json = await _client.get(
      '/sensor_readings',
      queryParameters: {'ac_ids': acIds},
    );
    return SensorReadings.fromJson(json);
  }
}
