class AcGroup {
  const AcGroup({
    required this.id,
    required this.groupName,
    required this.acIds,
  });

  final int id;
  final String groupName;
  final List<int> acIds;

  factory AcGroup.fromJson(Map<String, dynamic> json) => AcGroup(
        id: json['id'] as int,
        groupName: json['group_name'] as String,
        acIds: (json['ac_ids'] as List).map((e) => e as int).toList(),
      );
}