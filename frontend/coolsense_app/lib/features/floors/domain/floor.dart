/// Matches GET /floor/{building_id} and POST /floor responses.
class Floor {
  const Floor({
    required this.id,
    required this.floorName,
    required this.buildingId,
    this.totalAcs = 0,
  });

  final int id;
  final String floorName;
  final int buildingId;
  final int totalAcs;

  factory Floor.fromJson(Map<String, dynamic> json) => Floor(
        id: json['id'] as int,
        floorName: json['floor_name'] as String,
        buildingId: json['building_id'] as int,
        // Not present on POST /floor's response — defaults to 0 for a
        // freshly created floor, which is always correct there.
        totalAcs: json['total_acs'] as int? ?? 0,
      );
}

/// Matches GET /floor/{floor_id}/metrics.
class FloorMetrics {
  const FloorMetrics({
    required this.totalAcs,
    required this.activeAcs,
    required this.idleAcs,
    required this.avgTemperature,
  });

  final int totalAcs;
  final int activeAcs;
  final int idleAcs;
  final double? avgTemperature;

  factory FloorMetrics.fromJson(Map<String, dynamic> json) => FloorMetrics(
        totalAcs: json['total_acs'] as int,
        activeAcs: json['active_acs'] as int,
        idleAcs: json['idle_acs'] as int,
        avgTemperature: (json['avg_temperature'] as num?)?.toDouble(),
      );
}