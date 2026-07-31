/// features/stats/domain/stats_models.dart
///
/// Models for GET /stats/available-filters, /summary, /trend, /by-floor,
/// /by-hour, /comparison. Field names copied verbatim from api.md.
///
/// NOTE: /stats/comparison's bucket meaning depends on `filter`:
///   1D  -> 4 buckets (Morning/Afternoon/Evening/Night), today vs yesterday
///   7D  -> 7 buckets (Mon-Sun), this week vs last week
///   30D -> 4 buckets (Week 1-4), current 30D window vs prior 30D window
/// The `label` field already reflects this, so the UI should read labels
/// from the response rather than hardcoding "Mon..Sun" etc.

enum StatsFilter {
  oneD,
  sevenD,
  thirtyD;

  String get apiValue => switch (this) {
    StatsFilter.oneD => '1D',
    StatsFilter.sevenD => '7D',
    StatsFilter.thirtyD => '30D',
  };

  /// Display label for the filter tab. "Today" for 1D per the mockup;
  /// 7D/30D reuse the API string as-is.
  String get label => switch (this) {
    StatsFilter.oneD => 'Today',
    StatsFilter.sevenD => '7D',
    StatsFilter.thirtyD => '30D',
  };

  static StatsFilter fromApi(String value) => switch (value) {
    '1D' => StatsFilter.oneD,
    '7D' => StatsFilter.sevenD,
    '30D' => StatsFilter.thirtyD,
    _ => throw ArgumentError('Unknown stats filter from API: $value'),
  };
}

class AvailableFilters {
  const AvailableFilters(this.filters);

  final List<StatsFilter> filters;

  bool get hasData => filters.isNotEmpty;

  /// Whether a given tab should be enabled/tappable.
  bool isAvailable(StatsFilter filter) => filters.contains(filter);

  /// The filter the screen should land on: the first one available in
  /// canonical granularity order (1D, then 7D, then 30D) — i.e. the
  /// freshest view the user can actually see. This walks
  /// `StatsFilter.values` (fixed enum order) rather than trusting the
  /// API's array order, so it no longer depends on an unstated backend
  /// contract.
  StatsFilter? get defaultFilter {
    for (final f in StatsFilter.values) {
      if (filters.contains(f)) return f;
    }
    return null;
  }

  factory AvailableFilters.fromJson(Map<String, dynamic> json) {
    final raw = (json['available_filters'] as List).cast<String>();
    return AvailableFilters(raw.map(StatsFilter.fromApi).toList());
  }
}

class StatsSummary {
  const StatsSummary({
    required this.totalPowerUsage,
    required this.activeAcCount,
    required this.totalAcCount,
  });

  final double totalPowerUsage;
  final int activeAcCount;
  final int totalAcCount;

  factory StatsSummary.fromJson(Map<String, dynamic> json) {
    return StatsSummary(
      totalPowerUsage: (json['total_power_usage'] as num).toDouble(),
      activeAcCount: json['active_ac_count'] as int,
      totalAcCount: json['total_ac_count'] as int,
    );
  }
}

class TrendPoint {
  const TrendPoint({required this.label, required this.value});

  final String label;
  final double value;

  factory TrendPoint.fromJson(Map<String, dynamic> json) {
    return TrendPoint(
      label: json['label'] as String,
      value: (json['value'] as num).toDouble(),
    );
  }
}

class FloorStat {
  const FloorStat({
    required this.floorName,
    required this.value,
    required this.percentage,
  });

  final String floorName;
  final double value;
  final double percentage;

  /// TODO(backend): by-floor does not return per-floor AC counts
  /// (active/total). The mockup's Floor Breakdown table shows e.g. "9/12" —
  /// that column is dropped until the backend adds it (see handoff doc).

  factory FloorStat.fromEntry(String name, Map<String, dynamic> json) {
    return FloorStat(
      floorName: name,
      value: (json['value'] as num).toDouble(),
      percentage: (json['percentage'] as num).toDouble(),
    );
  }
}

class HourStat {
  const HourStat({
    required this.hour,
    required this.value,
    required this.intensity,
  });

  final int hour;
  final double value;
  final double intensity; // 0-1, pre-normalized by backend

  factory HourStat.fromJson(Map<String, dynamic> json) {
    return HourStat(
      hour: json['hour'] as int,
      value: (json['value'] as num).toDouble(),
      intensity: (json['intensity'] as num).toDouble(),
    );
  }
}

class ComparisonPoint {
  const ComparisonPoint({
    required this.label,
    required this.current,
    required this.previous,
  });

  final String label;
  final double current;
  final double previous;

  factory ComparisonPoint.fromJson(Map<String, dynamic> json) {
    return ComparisonPoint(
      label: json['label'] as String,
      current: (json['current'] as num).toDouble(),
      previous: (json['previous'] as num).toDouble(),
    );
  }
}

/// Bundle of everything the Stats screen needs for one (building, filter)
/// combination, excluding available-filters which is fetched once per
/// screen visit rather than per filter switch.
class StatsBundle {
  const StatsBundle({
    required this.summary,
    required this.trend,
    required this.byFloor,
    required this.byHour,
    required this.comparison,
  });

  final StatsSummary summary;
  final List<TrendPoint> trend;
  final List<FloorStat> byFloor;
  final List<HourStat> byHour;
  final List<ComparisonPoint> comparison;
}
