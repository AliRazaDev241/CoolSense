/// Matches GET /ac/floor/{floor_id}, POST /ac, PATCH /ac/{ac_id} responses.
class Ac {
  const Ac({
    required this.id,
    required this.deviceName,
    required this.brand,
    required this.model,
    required this.floorId,
    required this.isPowerOn,
    required this.temperature,
  });

  final int id;
  final String deviceName;
  final String brand;
  final String model;
  final int floorId;
  final bool isPowerOn;
  final double temperature;

  factory Ac.fromJson(Map<String, dynamic> json) => Ac(
        id: json['id'] as int,
        deviceName: json['device_name'] as String,
        brand: json['brand'] as String,
        model: json['model'] as String,
        floorId: json['floor_id'] as int,
        isPowerOn: json['is_power_on'] as bool,
        temperature: (json['temperature'] as num).toDouble(),
      );
}