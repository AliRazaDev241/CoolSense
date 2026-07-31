import '../../../core/network/api_client.dart';
import '../domain/ac_settings.dart';

/// Wraps GET /ACsettings/bulk (query-param ac_ids, NOT a body) and
/// PATCH /ACsettings/bulk.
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
}
