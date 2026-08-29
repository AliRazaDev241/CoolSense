import '../../../core/network/api_client.dart';

/// Wraps the two endpoints for registering/unregistering this device's
/// FCM token against the logged-in user — separate from
/// NotificationsService (the feed) and NotificationPreferencesService
/// (the toggles), same one-concern-per-service pattern as those.
class PushTokenService {
  PushTokenService(this._client);

  final ApiClient _client;

  Future<void> registerToken({required String fcmToken}) async {
  await _client.post(
    '/notifications/device-token',
    data: {'fcm_token': fcmToken},
  );
}

  Future<void> unregisterToken(String fcmToken) async {
    // ApiClient.delete only takes a body, and the backend reads
    // fcm_token as a query param — so it goes on the URL, not `data`.
    final encoded = Uri.encodeQueryComponent(fcmToken);
    await _client.delete('/notifications/device-token?fcm_token=$encoded');
  }
}