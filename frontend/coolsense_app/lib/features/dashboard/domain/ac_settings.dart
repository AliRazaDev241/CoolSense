/// Generic wrapper for GET /ACsettings aggregate fields.
class Aggregate<T> {
  const Aggregate({required this.value, required this.isMixed});

  final T value;
  final bool isMixed;

  factory Aggregate.fromJson(
    Map<String, dynamic> json,
    T Function(dynamic) parse,
  ) =>
      Aggregate(
        value: parse(json['value']),
        isMixed: json['is_mixed'] as bool,
      );
}

class AcSettings {
  const AcSettings({
    required this.temperature,
    required this.temperatureAnchor,
    required this.isPowerOn,
    required this.mode,
    required this.fanSpeed,
    required this.swingEnabled,
    required this.ecoMode,
  });

  final Aggregate<double> temperature;
  final double temperatureAnchor;
  final Aggregate<bool> isPowerOn;
  final Aggregate<String> mode;
  final Aggregate<String> fanSpeed;
  final Aggregate<bool> swingEnabled;
  final Aggregate<bool> ecoMode;

  factory AcSettings.fromJson(Map<String, dynamic> json) => AcSettings(
        temperature: Aggregate.fromJson(
          json['temperature'] as Map<String, dynamic>,
          (v) => (v as num).toDouble(),
        ),
        temperatureAnchor: (json['temperature_anchor'] as num).toDouble(),
        isPowerOn: Aggregate.fromJson(
          json['is_power_on'] as Map<String, dynamic>,
          (v) => v as bool,
        ),
        mode: Aggregate.fromJson(
          json['mode'] as Map<String, dynamic>,
          (v) => v as String,
        ),
        fanSpeed: Aggregate.fromJson(
          json['fan_speed'] as Map<String, dynamic>,
          (v) => v as String,
        ),
        swingEnabled: Aggregate.fromJson(
          json['swing_enabled'] as Map<String, dynamic>,
          (v) => v as bool,
        ),
        ecoMode: Aggregate.fromJson(
          json['eco_mode'] as Map<String, dynamic>,
          (v) => v as bool,
        ),
      );
}

/// Request body for PATCH /ACsettings/bulk. All fields optional except acIds.
class AcSettingsUpdate {
  const AcSettingsUpdate({
    required this.acIds,
    this.isPowerOn,
    this.temperature,
    this.fanSpeed,
    this.mode,
    this.swingEnabled,
    this.ecoMode,
  });

  final List<int> acIds;
  final bool? isPowerOn;
  final double? temperature;
  final String? fanSpeed;
  final String? mode;
  final bool? swingEnabled;
  final bool? ecoMode;

  Map<String, dynamic> toJson() => {
        'ac_ids': acIds,
        if (isPowerOn != null) 'is_power_on': isPowerOn,
        if (temperature != null) 'temperature': temperature,
        if (fanSpeed != null) 'fan_speed': fanSpeed,
        if (mode != null) 'mode': mode,
        if (swingEnabled != null) 'swing_enabled': swingEnabled,
        if (ecoMode != null) 'eco_mode': ecoMode,
      };
}