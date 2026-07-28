import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../data/analytics_service.dart';
import 'analytics_models.dart';

/// Loads all three analytics endpoints together on entry to the
/// Analytics tab (they're all needed for the one screen — no per-widget
/// lazy loading), and exposes a single isLoading/errorMessage pair
/// covering the combined fetch. Mirrors TechnicianProvider's shape.
class AnalyticsProvider extends ChangeNotifier {
  AnalyticsProvider({required AnalyticsService analyticsService})
      : _service = analyticsService;

  final AnalyticsService _service;

  DeviceAnalytics? deviceAnalytics;
  WeeklyEnergy? weeklyEnergy;
  UserAnalytics? userAnalytics;

  bool isLoading = false;
  String? errorMessage;

  bool get hasData =>
      deviceAnalytics != null && weeklyEnergy != null && userAnalytics != null;

  Future<void> load() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _service.fetchDeviceAnalytics(),
        _service.fetchWeeklyEnergy(),
        _service.fetchUserAnalytics(),
      ]);
      deviceAnalytics = results[0] as DeviceAnalytics;
      weeklyEnergy = results[1] as WeeklyEnergy;
      userAnalytics = results[2] as UserAnalytics;
    } catch (e) {
      errorMessage = e is ApiException ? e.message : e.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}