import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../data/notification_preferences_service.dart';

class NotificationPreferencesProvider extends ChangeNotifier {
  NotificationPreferencesProvider({
    required NotificationPreferencesService notificationPreferencesService,
  }) : _service = notificationPreferencesService;

  final NotificationPreferencesService _service;

  Map<String, bool> values = {};
  bool isLoading = false;
  String? errorMessage;

  Future<void> load() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final prefs = await _service.fetch();
      values = prefs.values;
    } catch (e) {
      errorMessage = e is ApiException ? e.message : e.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// Flips the switch immediately (optimistic UI — no spinner-per-toggle)
  Future<void> toggle(String key, bool newValue) async {
    final previous = values[key];
    values = {...values, key: newValue};
    notifyListeners();

    try {
      final prefs = await _service.update({key: newValue});
      values = prefs.values;
      notifyListeners();
    } catch (e) {
      values = {...values, key: previous ?? !newValue};
      errorMessage = e is ApiException ? e.message : e.toString();
      notifyListeners();
    }
  }
}