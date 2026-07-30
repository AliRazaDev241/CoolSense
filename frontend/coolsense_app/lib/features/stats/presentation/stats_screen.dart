/// features/stats/presentation/stats_screen.dart
///
/// Ported from the BuildingStatsScreen React mockup.
///
/// KNOWN GAPS (flagged, not silently handled — see chat):
///   - "Top Consumers" section: no backing endpoint in api.md. Omitted
///     entirely below. Backend TODO: needs a per-AC power ranking endpoint.
///   - Floor Breakdown table: mockup shows an "ACs" column (e.g. "9/12").
///     by-floor only returns {value, percentage} per floor, no AC counts.
///     Backend TODO: add active/total AC counts to /stats/by-floor.
///
/// ASSUMPTIONS (I don't have these files, adjust if wrong):
///   - `AuthProvider` exposes `activeBuildingId` (an int) for the current
///     user's building, matching "AuthProvider.setActiveBuilding" from the
///     handoff doc.
///   - Requires `fl_chart` in pubspec.yaml (`flutter pub add fl_chart`) —
///     not previously used anywhere else in this codebase per the handoff
///     doc, so this introduces a new dependency.
///   - No existing shared "Card" wrapper widget for Flutter yet (React had
///     one), so a private _StatsCard is defined at the bottom of this file.
///     Extract to shared/ui/ if other screens want the same rounded-card-
///     with-shadow look.

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/domain/auth_provider.dart';
import '../data/stats_api.dart';
import '../data/stats_service.dart';
import '../domain/stats_models.dart';

enum _LoadState { loading, noData, error, ready }

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  late final StatsService _service;

  _LoadState _state = _LoadState.loading;
  String? _error;

  // Holds the whole AvailableFilters object (not just the list) so both
  // the tab bar (which needs to know what's disabled) and the empty
  // state can query it.
  AvailableFilters? _availableFilters;
  StatsFilter? _selectedFilter;
  StatsBundle? _bundle;
  bool _filterSwitchLoading = false;

  @override
  void initState() {
    super.initState();
    _service = StatsService(context.read<StatsApi>());
    _init();
  }

  int? get _buildingId => context.read<AuthProvider>().activeBuildingId;

  Future<void> _init() async {
    setState(() {
      _state = _LoadState.loading;
      _error = null;
    });
    final buildingId = _buildingId;
    if (buildingId == null) {
      setState(() {
        _error = 'No active building found.';
        _state = _LoadState.error;
      });
      return;
    }
    try {
      final available = await _service.loadAvailableFilters(buildingId);
      if (!mounted) return;

      if (!available.hasData) {
        // No filter has enough data yet — store it anyway so the tab
        // bar can render all three tabs disabled, then show the empty
        // state instead of erroring out.
        setState(() {
          _availableFilters = available;
          _state = _LoadState.noData;
        });
        return;
      }

      final defaultFilter = available.defaultFilter!;
      final bundle = await _service.loadStats(buildingId, defaultFilter);
      if (!mounted) return;
      setState(() {
        _availableFilters = available;
        _selectedFilter = defaultFilter;
        _bundle = bundle;
        _state = _LoadState.ready;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _state = _LoadState.error;
      });
    }
  }

  Future<void> _onFilterSelected(StatsFilter filter) async {
    if (filter == _selectedFilter) return;
    // Defense in depth — the tab bar already disables taps on
    // unavailable filters, but don't trust the UI alone.
    if (_availableFilters?.isAvailable(filter) != true) return;
    final buildingId = _buildingId;
    if (buildingId == null) return;
    setState(() {
      _selectedFilter = filter;
      _filterSwitchLoading = true;
    });
    try {
      final bundle = await _service.loadStats(buildingId, filter);
      if (!mounted) return;
      setState(() {
        _bundle = bundle;
        _filterSwitchLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _state = _LoadState.error;
        _filterSwitchLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final availableFilters = _availableFilters;
    // Show the tab bar in both the ready and noData states, so the user
    // can see at a glance which windows are locked rather than the bar
    // just vanishing when there's nothing to show yet.
    final showTabs =
        availableFilters != null &&
        (_state == _LoadState.ready || _state == _LoadState.noData);

    return ColoredBox(
      color: theme.colorScheme.surfaceContainerLowest,
      child: SafeArea(
        child: Column(
          children: [
            const SizedBox(
              height: 12,
            ), // <-- gap between top bar and filter tabs
            if (showTabs)
              _FilterTabs(
                availableFilters: availableFilters,
                selected: _selectedFilter,
                onSelected: _onFilterSelected,
                theme: theme,
              ),
            Expanded(child: _buildBody(theme)),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(ThemeData theme) {
    switch (_state) {
      case _LoadState.loading:
        return const Center(child: CircularProgressIndicator());
      case _LoadState.error:
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Couldn\'t load stats',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  _error ?? '',
                  style: theme.textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton(onPressed: _init, child: const Text('Retry')),
              ],
            ),
          ),
        );
      case _LoadState.noData:
        return _EmptyStatsState(theme: theme);
      case _LoadState.ready:
        final bundle = _bundle!;
        return Stack(
          children: [
            ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                _KpiRow(summary: bundle.summary, theme: theme),
                const SizedBox(height: 16),
                _TrendCard(
                  points: bundle.trend,
                  filter: _selectedFilter!,
                  theme: theme,
                ),
                const SizedBox(height: 16),
                _ByFloorPieCard(floors: bundle.byFloor, theme: theme),
                const SizedBox(height: 16),
                _ByHourCard(hours: bundle.byHour, theme: theme),
                const SizedBox(height: 16),
                _ComparisonCard(points: bundle.comparison, theme: theme),
                const SizedBox(height: 16),
                _FloorBreakdownCard(floors: bundle.byFloor, theme: theme),
              ],
            ),
            if (_filterSwitchLoading)
              const Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: LinearProgressIndicator(minHeight: 2),
              ),
          ],
        );
    }
  }
}

class _FilterTabs extends StatelessWidget {
  const _FilterTabs({
    required this.availableFilters,
    required this.selected,
    required this.onSelected,
    required this.theme,
  });

  final AvailableFilters availableFilters;
  final StatsFilter? selected;
  final ValueChanged<StatsFilter> onSelected;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          // Always render all three filters, in canonical order, so the
          // user can see what's locked rather than only seeing what's
          // unlocked.
          children: StatsFilter.values.map((f) {
            final isAvailable = availableFilters.isAvailable(f);
            final isSelected = f == selected;

            final tab = AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: isSelected
                    ? theme.colorScheme.surface
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 6,
                        ),
                      ]
                    : null,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    f.label,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: !isAvailable
                          ? theme.colorScheme.onSurfaceVariant.withValues(
                              alpha: 0.38,
                            )
                          : isSelected
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (!isAvailable) ...[
                    const SizedBox(height: 2),
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 11,
                      color: theme.colorScheme.onSurfaceVariant.withValues(
                        alpha: 0.38,
                      ),
                    ),
                  ],
                ],
              ),
            );

            return Expanded(
              child: isAvailable
                  ? GestureDetector(onTap: () => onSelected(f), child: tab)
                  : Tooltip(
                      message: 'Not enough data yet for ${f.label}',
                      child: MouseRegion(
                        cursor: SystemMouseCursors.forbidden,
                        child: tab,
                      ),
                    ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

/// Shown when none of the three filters have enough data. Rather than a
/// bare "no data" sentence, this layers a message card over dimmed,
/// non-interactive placeholder charts — so the page still looks like the
/// stats page (same shapes, same layout) instead of a dead end.
class _EmptyStatsState extends StatelessWidget {
  const _EmptyStatsState({required this.theme});
  final ThemeData theme;

  static final _placeholderSummary = const StatsSummary(
    totalPowerUsage: 0,
    activeAcCount: 0,
    totalAcCount: 0,
  );

  static final _placeholderTrend = List.generate(
    6,
    (i) => const TrendPoint(label: '--', value: 0),
  );

  static const _placeholderFloors = [
    FloorStat(floorName: 'Floor 1', value: 0, percentage: 0),
    FloorStat(floorName: 'Floor 2', value: 0, percentage: 0),
  ];

  static final _placeholderHours = List.generate(
    24,
    (i) => const HourStat(hour: 0, value: 0, intensity: 0.06),
  );

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        IgnorePointer(
          child: Opacity(
            opacity: 0.35,
            child: ListView(
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                _KpiRow(summary: _placeholderSummary, theme: theme),
                const SizedBox(height: 16),
                _TrendCard(
                  points: _placeholderTrend,
                  filter: StatsFilter.oneD,
                  theme: theme,
                ),
                const SizedBox(height: 16),
                _ByFloorPieCard(floors: _placeholderFloors, theme: theme),
                const SizedBox(height: 16),
                _ByHourCard(hours: _placeholderHours, theme: theme),
              ],
            ),
          ),
        ),
        Positioned(
          top: 32,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 320),
              margin: const EdgeInsets.symmetric(horizontal: 24),
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.10),
                    blurRadius: 24,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.insights_outlined,
                      color: theme.colorScheme.primary,
                      size: 26,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'No stats yet',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Add an AC to a floor in this building to start '
                    'tracking power usage, trends, and reports here.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _KpiRow extends StatelessWidget {
  const _KpiRow({required this.summary, required this.theme});
  final StatsSummary summary;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatsCard(
            theme: theme,
            child: _kpiContent(
              label: 'Total Power',
              valueText: summary.totalPowerUsage.toStringAsFixed(1),
              unit: 'kWh',
              color: theme.colorScheme.primary,
              theme: theme,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatsCard(
            theme: theme,
            child: _kpiContent(
              label: 'Active ACs',
              valueText: '${summary.activeAcCount}',
              sub: '/ ${summary.totalAcCount} running',
              color: Colors.green,
              theme: theme,
            ),
          ),
        ),
      ],
    );
  }

  Widget _kpiContent({
    required String label,
    required String valueText,
    required Color color,
    required ThemeData theme,
    String? unit,
    String? sub,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: theme.textTheme.labelSmall?.copyWith(
            letterSpacing: 0.5,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              valueText,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            if (unit != null) ...[
              const SizedBox(width: 4),
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(unit, style: theme.textTheme.labelSmall),
              ),
            ],
          ],
        ),
        if (sub != null) Text(sub, style: theme.textTheme.bodySmall),
      ],
    );
  }
}

class _TrendCard extends StatelessWidget {
  const _TrendCard({
    required this.points,
    required this.filter,
    required this.theme,
  });
  final List<TrendPoint> points;
  final StatsFilter filter;
  final ThemeData theme;

  String get _subtitle => switch (filter) {
    StatsFilter.oneD => 'Today · hourly kWh',
    StatsFilter.sevenD => 'Last 7 Days · daily kWh',
    StatsFilter.thirtyD => 'Last 30 Days · weekly kWh',
  };

  @override
  Widget build(BuildContext context) {
    return _StatsCard(
      theme: theme,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Power Consumption Trend', style: theme.textTheme.titleSmall),
          Text(_subtitle, style: theme.textTheme.bodySmall),
          const SizedBox(height: 12),
          SizedBox(
            height: 110,
            child: points.isEmpty
                ? const SizedBox.shrink()
                : LineChart(
                    LineChartData(
                      gridData: const FlGridData(show: false),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        leftTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 20,
                            getTitlesWidget: (value, meta) {
                              final i = value.toInt();
                              if (i < 0 || i >= points.length)
                                return const SizedBox.shrink();
                              return Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  points[i].label,
                                  style: theme.textTheme.labelSmall,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      lineBarsData: [
                        LineChartBarData(
                          spots: [
                            for (var i = 0; i < points.length; i++)
                              FlSpot(i.toDouble(), points[i].value),
                          ],
                          isCurved: true,
                          preventCurveOverShooting:
                              true, // ← capital S, this was the typo
                          preventCurveOvershootingThreshold:
                              10.0, // optional, 10.0 is already the default — only add if you need to tune it
                          color: theme.colorScheme.primary,
                          barWidth: 2.5,
                          dotData: const FlDotData(show: true),
                          belowBarData: BarAreaData(
                            show: true,
                            color: theme.colorScheme.primary.withValues(
                              alpha: 0.15,
                            ),
                          ),
                        ),
                      ],
                      lineTouchData: LineTouchData(
                        touchTooltipData: LineTouchTooltipData(
                          getTooltipItems: (spots) => spots
                              .map(
                                (s) => LineTooltipItem(
                                  '${s.y} kWh',
                                  theme.textTheme.labelSmall!,
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _ByFloorPieCard extends StatelessWidget {
  const _ByFloorPieCard({required this.floors, required this.theme});
  final List<FloorStat> floors;
  final ThemeData theme;

  static const _palette = [
    Colors.blue,
    Colors.teal,
    Colors.purple,
    Colors.orange,
    Colors.pink,
  ];

  @override
  Widget build(BuildContext context) {
    final total = floors.fold<double>(0, (s, f) => s + f.value);
    return _StatsCard(
      theme: theme,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Power by Floor', style: theme.textTheme.titleSmall),
          Text(
            'Share of total building usage',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 108,
                height: 108,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    PieChart(
                      PieChartData(
                        sectionsSpace: 2,
                        centerSpaceRadius: 30,
                        sections: [
                          for (var i = 0; i < floors.length; i++)
                            PieChartSectionData(
                              value: floors[i].value,
                              color: _palette[i % _palette.length],
                              radius: 20,
                              showTitle: false,
                            ),
                        ],
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          total.toStringAsFixed(1),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text('kWh', style: theme.textTheme.labelSmall),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  children: [
                    for (var i = 0; i < floors.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        color: _palette[i % _palette.length],
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      floors[i].floorName,
                                      style: theme.textTheme.labelMedium,
                                    ),
                                  ],
                                ),
                                Text(
                                  '${floors[i].value} kWh',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: _palette[i % _palette.length],
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: total == 0 ? 0 : floors[i].value / total,
                                minHeight: 6,
                                backgroundColor:
                                    theme.colorScheme.surfaceContainerHigh,
                                color: _palette[i % _palette.length],
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ByHourCard extends StatelessWidget {
  const _ByHourCard({required this.hours, required this.theme});
  final List<HourStat> hours;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return _StatsCard(
      theme: theme,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Usage by Time of Day', style: theme.textTheme.titleSmall),
          Text(
            'Hourly intensity — darker = higher usage',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final h in hours)
                Expanded(
                  child: Container(
                    height: 28,
                    margin: const EdgeInsets.symmetric(horizontal: 1),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(
                        alpha: 0.05 + h.intensity * 0.85,
                      ),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('12am', style: theme.textTheme.labelSmall),
              Text('6am', style: theme.textTheme.labelSmall),
              Text('12pm', style: theme.textTheme.labelSmall),
              Text('6pm', style: theme.textTheme.labelSmall),
              Text('11pm', style: theme.textTheme.labelSmall),
            ],
          ),
        ],
      ),
    );
  }
}

class _ComparisonCard extends StatelessWidget {
  const _ComparisonCard({required this.points, required this.theme});
  final List<ComparisonPoint> points;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return _StatsCard(
      theme: theme,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Current vs Previous',
                    style: theme.textTheme.titleSmall,
                  ),
                  Text(
                    'See labels for the exact period comparison',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
              Row(
                children: [
                  _legendDot(theme.colorScheme.primary, 'This'),
                  const SizedBox(width: 8),
                  _legendDot(theme.colorScheme.outlineVariant, 'Last'),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 90,
            child: points.isEmpty
                ? const SizedBox.shrink()
                : BarChart(
                    BarChartData(
                      gridData: const FlGridData(show: false),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        leftTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {
                              final i = value.toInt();
                              if (i < 0 || i >= points.length)
                                return const SizedBox.shrink();
                              return Text(
                                points[i].label,
                                style: theme.textTheme.labelSmall,
                              );
                            },
                          ),
                        ),
                      ),
                      barGroups: [
                        for (var i = 0; i < points.length; i++)
                          BarChartGroupData(
                            x: i,
                            barRods: [
                              BarChartRodData(
                                toY: points[i].previous,
                                color: theme.colorScheme.outlineVariant,
                                width: 6,
                                borderRadius: BorderRadius.circular(2),
                              ),
                              BarChartRodData(
                                toY: points[i].current,
                                color: theme.colorScheme.primary,
                                width: 6,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: theme.textTheme.labelSmall),
      ],
    );
  }
}

class _FloorBreakdownCard extends StatelessWidget {
  const _FloorBreakdownCard({required this.floors, required this.theme});
  final List<FloorStat> floors;
  final ThemeData theme;

  static const _palette = [
    Colors.blue,
    Colors.teal,
    Colors.purple,
    Colors.orange,
    Colors.pink,
  ];

  @override
  Widget build(BuildContext context) {
    return _StatsCard(
      padding: EdgeInsets.zero,
      theme: theme,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Floor Breakdown', style: theme.textTheme.titleSmall),
                Text('Per-floor power usage', style: theme.textTheme.bodySmall),
                // Note: mockup's "ACs" column (e.g. "9/12") is dropped —
                // see TODO(backend) in stats_models.dart / stats_api.dart.
              ],
            ),
          ),
          for (var i = 0; i < floors.length; i++)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _palette[i % _palette.length],
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          floors[i].floorName,
                          style: theme.textTheme.labelLarge,
                        ),
                      ),
                      Text(
                        '${floors[i].value} kWh',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: _palette[i % _palette.length],
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${floors[i].percentage.round()}%',
                        style: theme.textTheme.labelSmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: floors[i].percentage / 100,
                      minHeight: 6,
                      backgroundColor: theme.colorScheme.surfaceContainerHigh,
                      color: _palette[i % _palette.length],
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

/// Private rounded-card-with-shadow wrapper. Extract to shared/ui/ if other
/// screens end up wanting the same look.
class _StatsCard extends StatelessWidget {
  const _StatsCard({required this.child, required this.theme, this.padding});
  final Widget child;
  final ThemeData theme;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }
}
