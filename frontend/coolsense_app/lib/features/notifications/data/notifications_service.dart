import '../../../core/network/api_client.dart';
import '../domain/notification_models.dart';

/// Thin wrapper over ApiClient for the notification feed endpoints.
/// Separate from a would-be NotificationPreferencesService — this is the
/// feed (what happened), not the toggle settings (what you want to hear
/// about) — matches how the backend keeps them as distinct concerns
/// even though both live under services/routers/notifications.py.
class NotificationsService {
  NotificationsService(this._client);

  final ApiClient _client;

  Future<NotificationsPage> fetchNotifications({
    bool unreadOnly = false,
    int limit = 50,
  }) async {
    final json = await _client.get(
      '/notifications',
      queryParameters: {'unread_only': unreadOnly, 'limit': limit},
    );
    return NotificationsPage.fromJson(json);
  }

  Future<NotificationItem> markAsRead(int id) async {
    final json = await _client.patch('/notifications/$id/read');
    return NotificationItem.fromJson(json);
  }

  /// Returns how many notifications were marked read.
  Future<int> markAllAsRead() async {
    final json = await _client.patch('/notifications/read-all');
    return json['marked_read'] as int;
  }

  /// Permanently deletes every notification for the current user.
  /// Returns how many were deleted.
  Future<int> clearAll() async {
    final json = await _client.delete('/notifications');
    return json['deleted'] as int;
  }
}