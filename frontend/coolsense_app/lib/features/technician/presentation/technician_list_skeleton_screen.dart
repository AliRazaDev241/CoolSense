// features/admin/presentation/technician_list_skeleton.dart
//
// Skeleton loading state for TechnicianListScreen's row list. The
// search field is rendered unconditionally by TechnicianListScreen
// itself (outside the loading check) — this widget must NOT duplicate
// it, only the technician rows below it.

import 'package:flutter/material.dart';

import '../../../core/constants/constants.dart';
import '../../../shared/ui/card.dart';
import '../../../shared/ui/shimmer_box.dart';

class TechnicianListSkeletonView extends StatelessWidget {
  const TechnicianListSkeletonView({super.key, this.itemCount = 3});

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < itemCount; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: _TechnicianRowSkeleton(),
          ),
      ],
    );
  }
}

class _TechnicianRowSkeleton extends StatelessWidget {
  const _TechnicianRowSkeleton();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                ShimmerBox(width: 120, height: 14), // username
                SizedBox(height: 6),
                ShimmerBox(width: 160, height: 12), // email
              ],
            ),
          ),
          const SizedBox(width: 8),
          const ShimmerBox(width: 20, height: 20, borderRadius: 4), // edit icon
          const SizedBox(width: 12),
          const ShimmerBox(
            width: 20,
            height: 20,
            borderRadius: 4,
          ), // delete icon
        ],
      ),
    );
  }
}
