// features/dashboard/presentation/skeleton_dashboard_screen.dart
//
// Loading placeholder for DashboardScreen. Mirrors TemperatureController /
// ControlCards / FilterSection's real paddings and AppCard chrome, with
// extra spacing between sections (24px) and within sections so it doesn't
// read as clumped the way tight shimmer bars did.

import 'package:flutter/material.dart';

import '../../../shared/ui/card.dart';
import '../../../shared/ui/shimmer_box.dart';

class SkeletonDashboardScreen extends StatelessWidget {
  const SkeletonDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const SingleChildScrollView(
      padding: EdgeInsets.only(bottom: 24),
      physics: NeverScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _TemperatureControllerSkeleton(),
          SizedBox(height: 24),
          _ControlCardsSkeleton(),
          SizedBox(height: 24),
          _FilterSectionSkeleton(),
        ],
      ),
    );
  }
}

/// Mirrors TemperatureController: AppCard(24h/20v padding) with a label,
/// big temp readout, thin progress bar, min/max row — then a
/// minus/power/plus row — then a room-temp/humidity info row.
class _TemperatureControllerSkeleton extends StatelessWidget {
  const _TemperatureControllerSkeleton();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Column(
        children: [
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: Column(
              children: [
                const ShimmerBox(width: 130, height: 11, borderRadius: 4),
                const SizedBox(height: 12),
                const ShimmerBox(width: 96, height: 60, borderRadius: 8),
                const SizedBox(height: 20),
                const Row(
                  children: [
                    Expanded(child: ShimmerBox(height: 4, borderRadius: 4)),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: const [
                    ShimmerBox(width: 26, height: 10, borderRadius: 4),
                    ShimmerBox(width: 26, height: 10, borderRadius: 4),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              ShimmerBox(width: 72, height: 52, borderRadius: 16),
              ShimmerBox(width: 58, height: 58, borderRadius: 16),
              ShimmerBox(width: 72, height: 52, borderRadius: 16),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _infoStatSkeleton(),
              Container(
                width: 1,
                height: 28,
                margin: const EdgeInsets.symmetric(horizontal: 24),
                color: Theme.of(context).dividerColor,
              ),
              _infoStatSkeleton(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoStatSkeleton() {
    return const Column(
      children: [
        ShimmerBox(width: 70, height: 11, borderRadius: 4),
        SizedBox(height: 6),
        ShimmerBox(width: 40, height: 14, borderRadius: 4),
      ],
    );
  }
}

/// Mirrors ControlCards: a 2-up row of _SelectTile-shaped AppCards
/// (label + value/chevron), then a 2-up row of _ToggleTile-shaped
/// AppCards (label + switch). minHeight keeps each tile from collapsing
/// down to its shimmer content's tiny intrinsic size.
class _ControlCardsSkeleton extends StatelessWidget {
  const _ControlCardsSkeleton();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Column(
        children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _selectTileSkeleton()),
                const SizedBox(width: 12),
                Expanded(child: _selectTileSkeleton()),
              ],
            ),
          ),
          const SizedBox(height: 16),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _toggleTileSkeleton()),
                const SizedBox(width: 12),
                Expanded(child: _toggleTileSkeleton()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _selectTileSkeleton() {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 88),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const ShimmerBox(width: 60, height: 11, borderRadius: 4),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: const [
                ShimmerBox(width: 72, height: 20, borderRadius: 4),
                ShimmerBox(width: 16, height: 16, borderRadius: 4),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _toggleTileSkeleton() {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 88),
      child: AppCard(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: const [
            ShimmerBox(width: 80, height: 16, borderRadius: 4),
            ShimmerBox(width: 44, height: 26, borderRadius: 13),
          ],
        ),
      ),
    );
  }
}

/// Mirrors FilterSection: the "FILTERS" label row, then the Groups
/// accordion header and the Floors accordion header — both collapsed,
/// matching the real screen's default _groupsOpen/_floorsOpen = false.
class _FilterSectionSkeleton extends StatelessWidget {
  const _FilterSectionSkeleton();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              ShimmerBox(width: 56, height: 11, borderRadius: 4),
              ShimmerBox(width: 70, height: 12, borderRadius: 4),
            ],
          ),
          const SizedBox(height: 12),
          _accordionHeaderSkeleton(label: 68),
          const SizedBox(height: 16),
          _accordionHeaderSkeleton(label: 56),
        ],
      ),
    );
  }

  Widget _accordionHeaderSkeleton({required double label}) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: AppCard(
        padding: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              ShimmerBox(width: label, height: 15, borderRadius: 4),
              const ShimmerBox(width: 20, height: 20, borderRadius: 4),
            ],
          ),
        ),
      ),
    );
  }
}
