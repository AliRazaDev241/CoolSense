import '../../../core/network/api_client.dart';
import '../domain/ac_settings.dart';

/// Wraps GET /ACsettings (query-param ac_ids, NOT a body — see api.md's
/// doc artifact note) and PATCH /ACsettings/bulk.
class AcSettingsApi {
  AcSettingsApi(this._client);

  final ApiClient _client;

  Future<AcSettings> fetchSettings(List<int> acIds) async {
    final json = await _client.get(
      '/ACsettings',
      queryParameters: {'ac_ids': acIds},
    );
    return AcSettings.fromJson(json);
  }

  Future<void> updateSettings(AcSettingsUpdate update) async {
    await _client.patch('/ACsettings/bulk', data: update.toJson());
  }
}