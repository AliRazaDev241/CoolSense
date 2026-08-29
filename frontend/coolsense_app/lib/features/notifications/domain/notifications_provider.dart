import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../data/notifications_service.dart';
import 'notification_models.dart';

/// Single source of truth for the notification bell: list, unread count
/// (for the badge), loading/error. Intended to be created once at app
/// level (like AuthProvider/ThemeController) so the unread badge can be
/// read from the top bar without every screen needing to load it itself
/// — call `load()` once after login/session restore, and again whenever
/// the bell is opened to catch up on anything new.
class NotificationsProvider extends ChangeNotifier {
  NotificationsProvider({required NotificationsService notificationsService})
      : _service = notificationsService;

  final NotificationsService _service;

  List<NotificationItem> notifications = [];
  int unreadCount = 0;
  bool isLoading = false;
  String? errorMessage;

  Future<void> load() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final page = await _service.fetchNotifications();
      notifications = page.notifications;
      unreadCount = page.unreadCount;
    } catch (e) {
      errorMessage = e is ApiException ? e.message : e.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// Marks one as read. Silently no-ops on failure (e.g. a flaky
  /// connection) rather than surfacing an error for what's a minor,
  /// easily-retried action — the notification just stays marked unread
  /// and the user can try again.
  Future<void> markAsRead(int id) async {
    NotificationItem? existing;
    for (final n in notifications) {
      if (n.id == id) {
        existing = n;
        break;
      }
    }
    if (existing == null || existing.isRead) return;

    try {
      await _service.markAsRead(id);
      notifications = [
        for (final n in notifications)
          if (n.id == id) n.copyWith(isRead: true) else n,
      ];
      unreadCount = notifications.where((n) => !n.isRead).length;
      notifyListeners();
    } catch (_) {
      // Best-effort — see doc comment above.
    }
  }

  Future<void> markAllAsRead() async {
    if (unreadCount == 0) return;

    try {
      await _service.markAllAsRead();
      notifications = [for (final n in notifications) n.copyWith(isRead: true)];
      unreadCount = 0;
      notifyListeners();
    } catch (_) {
      // Best-effort — see doc comment above.
    }
  }

  /// Permanently deletes every notification. Unlike the mark-read
  /// actions above, failure is surfaced (returns false) rather than
  /// silently swallowed — this is destructive, so the caller should
  /// know if it didn't actually happen and show the person something.
  Future<bool> clearAll() async {
    if (notifications.isEmpty) return true;

    try {
      await _service.clearAll();
      notifications = [];
      unreadCount = 0;
      notifyListeners();
      return true;
    } catch (e) {
      errorMessage = e is ApiException ? e.message : e.toString();
      notifyListeners();
      return false;
    }
  }
}