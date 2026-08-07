import '../../../core/network/api_client.dart';
import '../domain/notification_preference_models.dart';

class NotificationPreferencesService {
  NotificationPreferencesService(this._client);

  final ApiClient _client;

  Future<NotificationPreferences> fetch() async {
    final json = await _client.get('/notifications/preferences');
    return NotificationPreferences.fromJson(json);
  }

  /// [changes] should only contain the keys being toggled, not the full
  /// set — the backend does a partial merge and returns the full result.
  Future<NotificationPreferences> update(Map<String, bool> changes) async {
    final json = await _client.patch(
      '/notifications/preferences',
      data: {'preferences': changes},
    );
    return NotificationPreferences.fromJson(json);
  }
}