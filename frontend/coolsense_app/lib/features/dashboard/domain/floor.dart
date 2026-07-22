/// Matches GET /floor/{building_id}. If your floors feature already has
/// an identical Floor model, delete this and import that one instead.
class Floor {
  const Floor({
    required this.id,
    required this.floorName,
    required this.buildingId,
    required this.totalAcs,
  });

  final int id;
  final String floorName;
  final int buildingId;
  final int totalAcs;

  factory Floor.fromJson(Map<String, dynamic> json) => Floor(
        id: json['id'] as int,
        floorName: json['floor_name'] as String,
        buildingId: json['building_id'] as int,
        totalAcs: json['total_acs'] as int,
      );
}