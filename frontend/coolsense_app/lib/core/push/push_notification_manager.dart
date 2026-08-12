import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';

import '../../features/notifications/data/push_token_service.dart';
import '../../features/notifications/domain/notifications_provider.dart';

/// Must be top-level (not a class method), annotated exactly like this —
/// firebase_messaging runs it in a separate isolate when the app is
/// fully terminated and a push arrives.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // No-op: the system tray already shows the banner because the backend
  // sends a `notification` payload. The in-app feed picks up the new
  // row next time NotificationsProvider.load() runs (app foregrounded).
}

/// Requests notification permission, grabs the FCM token, registers it
/// with the backend, and keeps it in sync if it rotates. Call `init()`
/// once after the user is confirmed authenticated (see main.dart).
class PushNotificationManager {
  PushNotificationManager({
    required PushTokenService pushTokenService,
    required NotificationsProvider notificationsProvider,
  }) : _pushTokenService = pushTokenService,
       _notificationsProvider = notificationsProvider;

  final PushTokenService _pushTokenService;
  final NotificationsProvider _notificationsProvider;

  String? _registeredToken;

  Future<void> init() async {
    final messaging = FirebaseMessaging.instance;

    // Required at runtime on Android 13+ (POST_NOTIFICATIONS); no-op below it.
    await messaging.requestPermission();

    final token = await messaging.getToken();
    if (token != null) {
      await _registerToken(token);
    }

    // Token can rotate (reinstall, app data cleared, etc.).
    messaging.onTokenRefresh.listen(_registerToken);

    // App is open/foregrounded when a push lands — the backend already
    // created the in-app Notification row, so just refresh the feed
    // instead of showing a duplicate system-tray banner on top of it.
    FirebaseMessaging.onMessage.listen((_) => _notificationsProvider.load());
  }

  Future<void> _registerToken(String token) async {
    if (token == _registeredToken) return;
    try {
      await _pushTokenService.registerToken(
        fcmToken: token,
      );
      _registeredToken = token;
    } catch (_) {
      // Non-fatal — in-app notifications keep working without push.
    }
  }
}