// features/stats/presentation/stats_skeleton.dart
//
// Skeleton loading state for StatsScreen, shown instead of the spinner
// during _LoadState.loading. Shapes mirror the real cards (_KpiRow,
// _TrendCard, _ByFloorPieCard, _ByHourCard, _ComparisonCard,
// _FloorBreakdownCard) so layout doesn't jump once data arrives.

import 'package:flutter/material.dart';

import '../../../shared/ui/shimmer_box.dart';

class StatsSkeletonView extends StatelessWidget {
  const StatsSkeletonView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      physics: const NeverScrollableScrollPhysics(),
      children: [
        // KPI row
        Row(
          children: [
            Expanded(child: _skeletonCard(theme, height: 78)),
            const SizedBox(width: 12),
            Expanded(child: _skeletonCard(theme, height: 78)),
          ],
        ),
        const SizedBox(height: 16),
        // Trend chart card
        _skeletonCard(
          theme,
          height: 168,
          child: _titledChartPlaceholder(chartHeight: 110),
        ),
        const SizedBox(height: 16),
        // Pie card
        _skeletonCard(
          theme,
          height: 172,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ShimmerBox(width: 140, height: 14),
              const SizedBox(height: 6),
              const ShimmerBox(width: 180, height: 11),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const ShimmerBox(width: 108, height: 108, borderRadius: 54),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      children: List.generate(
                        3,
                        (_) => const Padding(
                          padding: EdgeInsets.only(bottom: 10),
                          child: ShimmerBox(height: 14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Hour intensity card
        _skeletonCard(
          theme,
          height: 108,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ShimmerBox(width: 160, height: 14),
              const SizedBox(height: 6),
              const ShimmerBox(width: 200, height: 11),
              const SizedBox(height: 12),
              const ShimmerBox(height: 28, borderRadius: 4),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Comparison bar card
        _skeletonCard(
          theme,
          height: 158,
          child: _titledChartPlaceholder(chartHeight: 90),
        ),
        const SizedBox(height: 16),
        // Floor breakdown list card
        _skeletonCard(
          theme,
          height: 220,
          padding: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ShimmerBox(width: 130, height: 14),
                const SizedBox(height: 6),
                const ShimmerBox(width: 150, height: 11),
                const SizedBox(height: 16),
                for (var i = 0; i < 3; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const ShimmerBox(height: 14),
                        const SizedBox(height: 6),
                        const ShimmerBox(height: 6, borderRadius: 4),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _titledChartPlaceholder({required double chartHeight}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ShimmerBox(width: 170, height: 14),
        const SizedBox(height: 6),
        const ShimmerBox(width: 120, height: 11),
        const SizedBox(height: 12),
        ShimmerBox(height: chartHeight, borderRadius: 8),
      ],
    );
  }

  Widget _skeletonCard(
    ThemeData theme, {
    required double height,
    Widget? child,
    EdgeInsetsGeometry padding = const EdgeInsets.all(16),
  }) {
    return Container(
      height: height,
      padding: child != null ? padding : EdgeInsets.zero,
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
