import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../data/logs_service.dart';
import 'logs_models.dart';

/// Single source of truth for the Logs screen: which log type is
/// selected, its entries, and loading/error state. Mirrors
/// TechnicianProvider/AnalyticsProvider's shape.
class LogsProvider extends ChangeNotifier {
  LogsProvider({required LogsService logsService}) : _service = logsService;

  final LogsService _service;

  LogType selectedType = LogType.app;
  List<LogEntry> entries = [];
  bool isLoading = true;
  String? errorMessage;

  Future<void> load() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final response = await _service.fetchLogs(selectedType);
      entries = response.entries;
    } catch (e) {
      errorMessage = e is ApiException ? e.message : e.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// Switch the active chip and reload — no-op if tapping the already-
  /// selected chip.
  Future<void> selectType(LogType type) async {
    if (type == selectedType) return;
    selectedType = type;
    await load();
  }
}
