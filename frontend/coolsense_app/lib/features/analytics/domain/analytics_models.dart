/// GET /analytics/devices — snapshot totals, not time-bucketed.
class DeviceAnalytics {
  const DeviceAnalytics({
    required this.totalDevices,
    required this.onlineDevices,
    required this.todayEnergyUsage,
  });

  final int totalDevices;
  final int onlineDevices;
  final double todayEnergyUsage;

  factory DeviceAnalytics.fromJson(Map<String, dynamic> json) {
    return DeviceAnalytics(
      totalDevices: json['total_devices'] as int,
      onlineDevices: json['online_devices'] as int,
      todayEnergyUsage: (json['today_energy_usage'] as num).toDouble(),
    );
  }
}

/// A single day's entry from `daily_breakdown`, and also the shape of
/// `peak_usage_day` / `lowest_usage_day` (same fields).
class DailyConsumption {
  const DailyConsumption({required this.date, required this.consumption});

  final DateTime date;
  final double consumption;

  factory DailyConsumption.fromJson(Map<String, dynamic> json) {
    return DailyConsumption(
      date: DateTime.parse(json['date'] as String),
      consumption: (json['consumption'] as num).toDouble(),
    );
  }
}

/// GET /analytics/devices/weekly.
class WeeklyEnergy {
  const WeeklyEnergy({
    required this.dailyBreakdown,
    required this.averageDailyConsumption,
    required this.peakUsageDay,
    required this.lowestUsageDay,
  });

  final List<DailyConsumption> dailyBreakdown;
  final double averageDailyConsumption;
  final DailyConsumption peakUsageDay;
  final DailyConsumption lowestUsageDay;

  factory WeeklyEnergy.fromJson(Map<String, dynamic> json) {
    return WeeklyEnergy(
      dailyBreakdown: (json['daily_breakdown'] as List<dynamic>)
          .map((e) => DailyConsumption.fromJson(e as Map<String, dynamic>))
          .toList(),
      averageDailyConsumption:
          (json['average_daily_consumption'] as num).toDouble(),
      peakUsageDay:
          DailyConsumption.fromJson(json['peak_usage_day'] as Map<String, dynamic>),
      lowestUsageDay: DailyConsumption.fromJson(
          json['lowest_usage_day'] as Map<String, dynamic>),
    );
  }
}

/// A single month's point from GET /analytics/users' `points` array.
class UserGrowthPoint {
  const UserGrowthPoint({required this.label, required this.count});

  final String label;
  final int count;

  factory UserGrowthPoint.fromJson(Map<String, dynamic> json) {
    return UserGrowthPoint(
      label: json['label'] as String,
      count: json['count'] as int,
    );
  }
}

/// GET /analytics/users. [growthPercentage] is null when there's no
/// prior-month data to compare against (per api.md) — callers must
/// handle that case explicitly rather than assuming a number.
class UserAnalytics {
  const UserAnalytics({required this.points, this.growthPercentage});

  final List<UserGrowthPoint> points;
  final double? growthPercentage;

  factory UserAnalytics.fromJson(Map<String, dynamic> json) {
    return UserAnalytics(
      points: (json['points'] as List<dynamic>)
          .map((e) => UserGrowthPoint.fromJson(e as Map<String, dynamic>))
          .toList(),
      growthPercentage: (json['growth_percentage'] as num?)?.toDouble(),
    );
  }
}