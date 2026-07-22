import 'floor.dart';

/// Pairs a Floor with its metrics — mirrors FloorWithAcs in
/// dashboard_service.dart. Used by floor_screen.dart for the per-floor
/// ON/OFF + avg-temp badges.
class FloorWithMetrics {
  const FloorWithMetrics({required this.floor, required this.metrics});

  final Floor floor;
  final FloorMetrics metrics;
}