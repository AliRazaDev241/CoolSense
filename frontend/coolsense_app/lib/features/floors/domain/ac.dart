class Ac {
  final int id;
  final String deviceName;
  final String brand;
  final String model;
  final int floorId;
  final bool isSetupComplete;
  final bool? isPowerOn;
  final double? temperature;

  Ac({
    required this.id,
    required this.deviceName,
    required this.brand,
    required this.model,
    required this.floorId,
    required this.isSetupComplete,
    this.isPowerOn,
    this.temperature,
  });

  factory Ac.fromJson(Map<String, dynamic> json) {
    return Ac(
      id: json['id'] as int,
      deviceName: json['device_name'] as String,
      brand: json['brand'] as String,
      model: json['model'] as String? ?? '',
      floorId: json['floor_id'] as int,
      isSetupComplete: json['is_setup_complete'] as bool,
      isPowerOn: json['is_power_on'] as bool?,
      temperature: (json['temperature'] as num?)?.toDouble(),
    );
  }
}
