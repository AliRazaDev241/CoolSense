// features/schedule/presentation/skeleton_schedule_list_screen.dart
//
// Loading placeholder for ScheduleListScreen. Schedule counts are
// unknown until _load() resolves, so this uses a FIXED placeholder
// card count rather than guessing the real number — mismatches between
// skeleton-card-count and real-card-count are expected/normal for
// skeleton loaders. isManager is already resolved via AuthProvider
// before this screen mounts, so the Edit/Delete row skeleton can be
// shown/hidden correctly (not guessed).
//
// Mirrors _ScheduleCard's exact structure: title+badge row, 7 DayChip
// circles (28px), Start/End stat-box row, Temp/Mode/Fan stat-box row,
// the bordered 3-segment StatusToggleBtn row, and (for managers) the
// Edit/Delete button row — so the skeleton-to-content swap doesn't
// jump/reflow.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/constants.dart';
import '../../../shared/ui/card.dart';
import '../../../shared/ui/shimmer_box.dart';
import '../../auth/domain/auth_provider.dart';

const int _kSkeletonScheduleCards = 1;

class SkeletonScheduleListScreen extends StatelessWidget {
  const SkeletonScheduleListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isManager = context.watch<AuthProvider>().isManager;

    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.md),
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _kSkeletonScheduleCards,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, i) => _ScheduleCardSkeleton(isManager: isManager),
    );
  }
}

class _ScheduleCardSkeleton extends StatelessWidget {
  const _ScheduleCardSkeleton({required this.isManager});
  final bool isManager;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Title + status badge row ──────────────────────
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    ShimmerBox(width: 130, height: 16, borderRadius: 4),
                    SizedBox(height: 6),
                    ShimmerBox(width: 80, height: 12, borderRadius: 4),
                  ],
                ),
              ),
              const ShimmerBox(width: 52, height: 16, borderRadius: 4),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),

          // ── Day chips row (7x 28px circles) ───────────────
          Row(
            children: [
              for (var i = 0; i < 7; i++) ...[
                const ShimmerBox(width: 28, height: 28, borderRadius: 14),
                if (i != 6) const SizedBox(width: 4),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.sm),

          // ── Start / End stat boxes ────────────────────────
          Row(
            children: [
              Expanded(child: _statBoxSkeleton()),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: _statBoxSkeleton()),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),

          // ── Temp / Mode / Fan stat boxes ──────────────────
          Row(
            children: [
              Expanded(child: _statBoxSkeleton()),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: _statBoxSkeleton()),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: _statBoxSkeleton()),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),

          // ── Power / Eco / Schedule toggle row ─────────────
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: theme.dividerColor),
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.all(4),
            child: Row(
              children: [
                _toggleSegmentSkeleton(),
                Container(width: 1, height: 36, color: theme.dividerColor),
                _toggleSegmentSkeleton(),
                Container(width: 1, height: 36, color: theme.dividerColor),
                _toggleSegmentSkeleton(),
              ],
            ),
          ),

          // ── Edit / Delete row (managers only) ─────────────
          if (isManager) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(child: _actionButtonSkeleton()),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: _actionButtonSkeleton()),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// Mirrors _StatBox: bordered container, vertical:sm padding, label
  /// line + value line stacked and centered.
  Widget _statBoxSkeleton() {
    return Builder(
      builder: (context) {
        final theme = Theme.of(context);
        return Container(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          decoration: BoxDecoration(
            border: Border.all(color: theme.dividerColor),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ShimmerBox(width: 28, height: 11, borderRadius: 4),
              SizedBox(height: 4),
              ShimmerBox(width: 40, height: 14, borderRadius: 4),
            ],
          ),
        );
      },
    );
  }

  /// Mirrors StatusToggleBtn: icon-sized box over a label-sized box,
  /// vertical:8 padding, centered in an Expanded segment.
  Widget _toggleSegmentSkeleton() {
    return const Expanded(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ShimmerBox(width: 18, height: 18, borderRadius: 4),
            SizedBox(height: 4),
            ShimmerBox(width: 44, height: 11, borderRadius: 4),
          ],
        ),
      ),
    );
  }

  /// Mirrors the OutlinedButton Edit/Delete pair — standard Material
  /// button height is 36-40px; matched here at 38.
  Widget _actionButtonSkeleton() {
    return Builder(
      builder: (context) {
        final theme = Theme.of(context);
        return Container(
          height: 38,
          decoration: BoxDecoration(
            border: Border.all(color: theme.dividerColor),
            borderRadius: BorderRadius.circular(8),
          ),
          alignment: Alignment.center,
          child: const ShimmerBox(width: 40, height: 13, borderRadius: 4),
        );
      },
    );
  }
}
