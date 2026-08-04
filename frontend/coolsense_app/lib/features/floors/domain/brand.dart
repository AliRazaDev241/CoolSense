/// Read-only lookup entity from GET /brands/. Used to populate the
/// brand dropdown on Add/Edit AC screens. Distinct from AC.brand,
/// which is still a plain string until the backend switches to
/// brand_id + a join.
class Brand {
  final int id;
  final String brandName;

  const Brand({required this.id, required this.brandName});

  factory Brand.fromJson(Map<String, dynamic> json) =>
      Brand(id: json['id'] as int, brandName: json['brand_name'] as String);
}
