class SensorReadings {
  const SensorReadings({
    required this.surroundingTemperature,
    required this.roomHumidity,
    required this.powerUsage,
    required this.currentConsumption,
    required this.voltage,
    required this.acCount,
  });

  final double? surroundingTemperature;
  final double? roomHumidity;
  final double? powerUsage;
  final double? currentConsumption;
  final double? voltage;
  final int acCount;

  factory SensorReadings.fromJson(Map<String, dynamic> json) => SensorReadings(
    surroundingTemperature: (json['surrounding_temperature'] as num?)
        ?.toDouble(),
    roomHumidity: (json['room_humidity'] as num?)?.toDouble(),
    powerUsage: (json['power_usage'] as num?)?.toDouble(),
    currentConsumption: (json['current_consumption'] as num?)?.toDouble(),
    voltage: (json['voltage'] as num?)?.toDouble(),
    acCount: json['ac_count'] as int? ?? 0,
  );
}
