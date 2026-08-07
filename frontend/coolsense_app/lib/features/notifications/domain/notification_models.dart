/// Domain models for the in-app notification feed.
/// Backed by GET /notifications, PATCH /notifications/{id}/read,
/// PATCH /notifications/read-all.

/// One notification record. [type] matches a notification-preference key
/// (e.g. "member_join_alerts", "ac_control_alerts") — used here only to
/// pick a display icon, not for any filtering logic.
class NotificationItem {
  const NotificationItem({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.isRead,
    required this.createdAt,
  });

  final int id;
  final String type;
  final String title;
  final String message;
  final bool isRead;
  final DateTime createdAt;

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    return NotificationItem(
      id: json['id'] as int,
      type: json['type'] as String,
      title: json['title'] as String,
      message: json['message'] as String,
      isRead: json['is_read'] as bool,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  NotificationItem copyWith({bool? isRead}) {
    return NotificationItem(
      id: id,
      type: type,
      title: title,
      message: message,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
    );
  }
}

/// GET /notifications' response shape: the list plus a ready-made unread
/// count for the bell badge, so the badge doesn't need a second request
/// or a client-side count that can drift from the server's.
class NotificationsPage {
  const NotificationsPage({required this.notifications, required this.unreadCount});

  final List<NotificationItem> notifications;
  final int unreadCount;

  factory NotificationsPage.fromJson(Map<String, dynamic> json) {
    return NotificationsPage(
      notifications: (json['notifications'] as List<dynamic>)
          .map((e) => NotificationItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      unreadCount: json['unread_count'] as int,
    );
  }
}