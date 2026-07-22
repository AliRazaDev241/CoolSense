/// Domain enums mirroring the exact string values used by the backend
/// (see api.md). Each enum carries its wire value in `apiValue` and a
/// `fromApi` factory so json parsing never relies on `.name` matching
/// the backend's casing/format by accident.

enum AcMode {
  cool('cool'),
  heat('heat'),
  fan('fan'),
  dry('dry'),
  auto('auto');

  const AcMode(this.apiValue);
  final String apiValue;

  static AcMode fromApi(String value) => AcMode.values.firstWhere(
        (e) => e.apiValue == value,
        orElse: () => throw ArgumentError('Unknown AcMode: $value'),
      );
}

enum FanSpeed {
  auto('auto'),
  low('low'),
  medium('medium'),
  high('high');

  const FanSpeed(this.apiValue);
  final String apiValue;

  static FanSpeed fromApi(String value) => FanSpeed.values.firstWhere(
        (e) => e.apiValue == value,
        orElse: () => throw ArgumentError('Unknown FanSpeed: $value'),
      );
}

/// Building type — also doubles as the manager-tier label
/// (home -> HomeOwner, office -> OfficeManager) per the backend's
/// unified Manager actor design.
enum BuildingType {
  home('home'),
  office('office');

  const BuildingType(this.apiValue);
  final String apiValue;

  static BuildingType fromApi(String value) => BuildingType.values.firstWhere(
        (e) => e.apiValue == value,
        orElse: () => throw ArgumentError('Unknown BuildingType: $value'),
      );
}

enum InviteType {
  singleUse('single_use'),
  reusable('reusable');

  const InviteType(this.apiValue);
  final String apiValue;

  static InviteType fromApi(String value) => InviteType.values.firstWhere(
        (e) => e.apiValue == value,
        orElse: () => throw ArgumentError('Unknown InviteType: $value'),
      );
}

/// Stats page time filter — 1D / 7D / 30D as returned by
/// /stats/available-filters and accepted by every /stats/* endpoint.
enum StatsFilter {
  oneDay('1D'),
  sevenDay('7D'),
  thirtyDay('30D');

  const StatsFilter(this.apiValue);
  final String apiValue;

  static StatsFilter fromApi(String value) => StatsFilter.values.firstWhere(
        (e) => e.apiValue == value,
        orElse: () => throw ArgumentError('Unknown StatsFilter: $value'),
      );
}