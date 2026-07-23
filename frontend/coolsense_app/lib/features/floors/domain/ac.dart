class Ac {
  final int id;
  final String deviceName;
  final String brand;
  final String model;
  final int floorId;
  final bool? isPowerOn;      // nullable — no settings yet on a new AC
  final double? temperature;  // nullable — same reason

  Ac({
    required this.id,
    required this.deviceName,
    required this.brand,
    required this.model,
    required this.floorId,
    this.isPowerOn,
    this.temperature,
  });

  factory Ac.fromJson(Map<String, dynamic> json) {
    return Ac(
      id: json['id'] as int,
      deviceName: json['device_name'] as String,
      brand: json['brand'] as String,
      model: json['model'] as String,
      floorId: json['floor_id'] as int,
      isPowerOn: json['is_power_on'] as bool?,       // was `as bool`
      temperature: (json['temperature'] as num?)?.toDouble(), // was `as bool`/int cast
    );
  }
}