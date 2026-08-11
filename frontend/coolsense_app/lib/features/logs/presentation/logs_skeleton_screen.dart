// features/admin/presentation/logs_skeleton_screen.dart
//
// Skeleton loading state for LogsScreen's body only. The chip row is
// rendered by LogsScreen itself (always live, never swapped) — this
// widget must NOT duplicate it, or two chip rows stack during loading.

import 'package:flutter/material.dart';

import '../../../core/constants/constants.dart';
import '../../../shared/ui/card.dart';
import '../../../shared/ui/shimmer_box.dart';

class LogsSkeletonView extends StatelessWidget {
  const LogsSkeletonView({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      physics: const NeverScrollableScrollPhysics(),
      children: [
        AppCard(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < 20; i++) ...[
                const _LogLineSkeleton(),
                if (i < 19)
                  Divider(height: 1, color: Theme.of(context).dividerColor),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _LogLineSkeleton extends StatelessWidget {
  const _LogLineSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: ShimmerBox(height: 15, borderRadius: 2),
    );
  }
}
