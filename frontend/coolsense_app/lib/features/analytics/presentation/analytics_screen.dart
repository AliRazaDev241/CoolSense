import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/constants.dart';
import '../../../shared/ui/card.dart';
import '../domain/analytics_provider.dart';
import 'analytics_skeleton_screen.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AnalyticsProvider>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<AnalyticsProvider>();

    if (provider.isLoading && !provider.hasData) {
      return const AnalyticsSkeletonView();
    }

    if (provider.errorMessage != null && !provider.hasData) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                provider.errorMessage!,
                textAlign: TextAlign.center,
                style: TextStyle(color: theme.colorScheme.error),
              ),
              const SizedBox(height: AppSpacing.md),
              OutlinedButton(
                onPressed: provider.load,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (!provider.hasData) return const SizedBox.shrink();

    final devices = provider.deviceAnalytics!;
    final weekly = provider.weeklyEnergy!;
    final users = provider.userAnalytics!;

    return RefreshIndicator(
      onRefresh: provider.load,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          const _SectionLabel('OVERVIEW'),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: _SummaryCard(
                  title: 'Online Devices',
                  value: '${devices.onlineDevices} / ${devices.totalDevices}',
                  subtitle: 'Currently Connected',
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _SummaryCard(
                  title: "Today's Energy",
                  value: _formatEnergy(devices.todayEnergyUsage),
                  subtitle: 'Live Usage',
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          const Divider(),
          const SizedBox(height: AppSpacing.lg),
          const _SectionLabel('USER ANALYTICS'),
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Monthly User Growth',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: AppSpacing.sm),
                _LineChart(
                  values: users.points.map((p) => p.count.toDouble()).toList(),
                  labels: users.points.map((p) => p.label).toList(),
                ),
                const SizedBox(height: 4),
                Text(
                  _formatGrowth(users.growthPercentage),
                  style: TextStyle(fontSize: 12, color: theme.hintColor),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const Divider(),
          const SizedBox(height: AppSpacing.lg),
          const _SectionLabel('DEVICE ANALYTICS'),
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Energy Usage',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: AppSpacing.sm),
                _BarChart(
                  values: weekly.dailyBreakdown
                      .map((d) => d.consumption)
                      .toList(),
                  labels: weekly.dailyBreakdown
                      .map((d) => _weekdayAbbrev(d.date))
                      .toList(),
                ),
                const SizedBox(height: AppSpacing.sm),
                const Divider(),
                _StatRow(
                  label: 'Average Daily Consumption',
                  value: _formatEnergy(weekly.averageDailyConsumption),
                ),
                _StatRow(
                  label: 'Peak Usage Day',
                  value: _weekdayFullName(weekly.peakUsageDay.date),
                ),
                _StatRow(
                  label: 'Lowest Usage Day',
                  value: _weekdayFullName(weekly.lowestUsageDay.date),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _formatEnergy(double value) {
  final rounded = value.roundToDouble();
  final display = (value - rounded).abs() < 0.05
      ? rounded.toInt().toString()
      : value.toStringAsFixed(1);
  return '$display kWh';
}

String _formatGrowth(double? growthPercentage) {
  if (growthPercentage == null) {
    return 'Not enough data yet for a monthly comparison';
  }
  final sign = growthPercentage >= 0 ? '+' : '';
  return '$sign${growthPercentage.toStringAsFixed(0)}% User Growth This Month';
}

const _weekdayAbbrevs = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _weekdayFullNames = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

// DateTime.weekday is 1 (Monday) .. 7 (Sunday).
String _weekdayAbbrev(DateTime date) => _weekdayAbbrevs[date.weekday - 1];
String _weekdayFullName(DateTime date) => _weekdayFullNames[date.weekday - 1];

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.2,
        color: Theme.of(context).colorScheme.outline,
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.title,
    required this.value,
    required this.subtitle,
  });

  final String title;
  final String value;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontSize: 12, color: theme.hintColor)),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(fontSize: 11, color: theme.hintColor),
          ),
        ],
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 12, color: theme.hintColor)),
          Text(
            value,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}

/// Wireframe-style line chart — thin stroke, small dots, no fill —
/// matching the React mockup's LineChart exactly. [values] and [labels]
/// must be the same length.
class _LineChart extends StatelessWidget {
  const _LineChart({required this.values, required this.labels});

  final List<double> values;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      height: 130,
      width: double.infinity,
      child: CustomPaint(
        painter: _LineChartPainter(
          values: values,
          labels: labels,
          lineColor: theme.colorScheme.onSurface,
          axisColor: theme.dividerColor,
          labelColor: theme.hintColor,
        ),
      ),
    );
  }
}

class _LineChartPainter extends CustomPainter {
  _LineChartPainter({
    required this.values,
    required this.labels,
    required this.lineColor,
    required this.axisColor,
    required this.labelColor,
  });

  final List<double> values;
  final List<String> labels;
  final Color lineColor;
  final Color axisColor;
  final Color labelColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    const pad = 14.0;
    const labelSpace = 16.0;
    final chartHeight = size.height - labelSpace;
    final maxValue = values.reduce((a, b) => a > b ? a : b);
    final safeMax = maxValue <= 0 ? 1.0 : maxValue;

    final axisPaint = Paint()
      ..color = axisColor
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(pad, chartHeight - pad),
      Offset(size.width - pad, chartHeight - pad),
      axisPaint,
    );

    final points = <Offset>[];
    for (var i = 0; i < values.length; i++) {
      final x = values.length == 1
          ? size.width / 2
          : pad + (i * (size.width - pad * 2)) / (values.length - 1);
      final y =
          chartHeight - pad - (values[i] / safeMax) * (chartHeight - pad * 2);
      points.add(Offset(x, y));
    }

    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path, linePaint);

    final dotPaint = Paint()..color = lineColor;
    for (final p in points) {
      canvas.drawCircle(p, 2.5, dotPaint);
    }

    for (var i = 0; i < labels.length; i++) {
      final tp = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: TextStyle(fontSize: 9, color: labelColor),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(points[i].dx - tp.width / 2, size.height - labelSpace + 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LineChartPainter oldDelegate) {
    return oldDelegate.values != values || oldDelegate.labels != labels;
  }
}

/// Wireframe-style bar chart — outlined (unfilled) bars, matching the
/// React mockup's BarChart exactly.
class _BarChart extends StatelessWidget {
  const _BarChart({required this.values, required this.labels});

  final List<double> values;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      height: 130,
      width: double.infinity,
      child: CustomPaint(
        painter: _BarChartPainter(
          values: values,
          labels: labels,
          barColor: theme.colorScheme.onSurface,
          axisColor: theme.dividerColor,
          labelColor: theme.hintColor,
        ),
      ),
    );
  }
}

class _BarChartPainter extends CustomPainter {
  _BarChartPainter({
    required this.values,
    required this.labels,
    required this.barColor,
    required this.axisColor,
    required this.labelColor,
  });

  final List<double> values;
  final List<String> labels;
  final Color barColor;
  final Color axisColor;
  final Color labelColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    const pad = 14.0;
    const labelSpace = 16.0;
    final chartHeight = size.height - labelSpace;
    final maxValue = values.reduce((a, b) => a > b ? a : b);
    final safeMax = maxValue <= 0 ? 1.0 : maxValue;

    final axisPaint = Paint()
      ..color = axisColor
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(pad, chartHeight - pad),
      Offset(size.width - pad, chartHeight - pad),
      axisPaint,
    );

    final slot = (size.width - pad * 2) / values.length;
    final barWidth = (slot * 0.55).clamp(6.0, 24.0);

    final barPaint = Paint()
      ..color = barColor
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    for (var i = 0; i < values.length; i++) {
      final barHeight = (values[i] / safeMax) * (chartHeight - pad * 2);
      final x = pad + i * slot + (slot - barWidth) / 2;
      final y = chartHeight - pad - barHeight;
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, barWidth, barHeight),
        const Radius.circular(2),
      );
      canvas.drawRRect(rect, barPaint);

      if (i < labels.length) {
        final tp = TextPainter(
          text: TextSpan(
            text: labels[i],
            style: TextStyle(fontSize: 9, color: labelColor),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(
          canvas,
          Offset(x + barWidth / 2 - tp.width / 2, size.height - labelSpace + 2),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BarChartPainter oldDelegate) {
    return oldDelegate.values != values || oldDelegate.labels != labels;
  }
}
