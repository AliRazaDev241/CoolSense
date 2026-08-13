// features/admin/presentation/analytics_skeleton_screen.dart
//
// Skeleton loading state for AnalyticsScreen. Mirrors the real layout —
// overview KPI row, user-growth card, device-energy card — so the page
// doesn't jump once devices/weekly/users data arrives. Unlike
// LogsSkeletonView, AnalyticsScreen swaps its ENTIRE body (no live chip
// row sits outside it), so this covers everything top to bottom.

import 'package:flutter/material.dart';

import '../../../core/constants/constants.dart';
import '../../../shared/ui/card.dart';
import '../../../shared/ui/shimmer_box.dart';

class AnalyticsSkeletonView extends StatelessWidget {
  const AnalyticsSkeletonView({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      physics: const NeverScrollableScrollPhysics(),
      children: [
        const ShimmerBox(width: 80, height: 11), // "OVERVIEW" label
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(child: _summaryCardSkeleton()),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: _summaryCardSkeleton()),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        const Divider(),
        const SizedBox(height: AppSpacing.lg),
        const ShimmerBox(width: 140, height: 11), // "USER ANALYTICS" label
        const SizedBox(height: AppSpacing.sm),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ShimmerBox(width: 160, height: 15), // "Monthly User Growth"
              const SizedBox(height: AppSpacing.sm),
              const ShimmerBox(height: 130, borderRadius: 8), // chart area
              const SizedBox(height: 4),
              const ShimmerBox(width: 200, height: 12), // growth caption
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const Divider(),
        const SizedBox(height: AppSpacing.lg),
        const ShimmerBox(width: 150, height: 11), // "DEVICE ANALYTICS" label
        const SizedBox(height: AppSpacing.sm),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ShimmerBox(width: 110, height: 15), // "Energy Usage"
              const SizedBox(height: AppSpacing.sm),
              const ShimmerBox(height: 130, borderRadius: 8), // chart area
              const SizedBox(height: AppSpacing.sm),
              const Divider(),
              for (var i = 0; i < 3; i++) const _StatRowSkeleton(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _summaryCardSkeleton() {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          ShimmerBox(width: 90, height: 12), // title
          SizedBox(height: 4),
          ShimmerBox(width: 70, height: 20), // value
          SizedBox(height: 4),
          ShimmerBox(width: 100, height: 11), // subtitle
        ],
      ),
    );
  }
}

class _StatRowSkeleton extends StatelessWidget {
  const _StatRowSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          ShimmerBox(width: 140, height: 12),
          ShimmerBox(width: 60, height: 13),
        ],
      ),
    );
  }
}
