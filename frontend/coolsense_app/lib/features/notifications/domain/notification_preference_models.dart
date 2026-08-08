class NotificationPreferences {
  const NotificationPreferences({required this.values});
  final Map<String, bool> values;

  factory NotificationPreferences.fromJson(Map<String, dynamic> json) {
    final raw = json['preferences'] as Map<String, dynamic>;
    return NotificationPreferences(
      values: raw.map((key, value) => MapEntry(key, value as bool)),
    );
  }
}