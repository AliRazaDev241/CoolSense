// features/floor/presentation/skeleton_floor_screen.dart
//
// Loading placeholder for FloorScreen. Floor counts are unknown until
// _load() resolves, so this uses a FIXED placeholder tile count rather
// than guessing the real number — mismatches between skeleton-tile-count
// and real-tile-count are expected/normal for skeleton loaders. The
// 2x2 stat grid is always exactly 4 cards regardless of data, so that
// part is not a guess — it mirrors FloorScreen's real GridView exactly.
//
// Mirrors: the search TextField, GridView.count(2 cols, aspect 1.6) of
// 4 _StatCard-shaped AppCards, then N _FloorTile-shaped AppCards (name
// row with delete+chevron icon slots, then a chip row) — so the
// skeleton-to-content swap doesn't jump/reflow.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../shared/ui/card.dart';
import '../../../shared/ui/shimmer_box.dart';
import '../../auth/domain/auth_provider.dart';

const int _kSkeletonFloorTiles = 2;

class SkeletonFloorScreen extends StatelessWidget {
  const SkeletonFloorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isManager = context.watch<AuthProvider>().isManager;

    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: _SearchFieldSkeleton(),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            physics: const NeverScrollableScrollPhysics(),
            children: [
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.6,
                children: const [
                  _StatCardSkeleton(),
                  _StatCardSkeleton(),
                  _StatCardSkeleton(),
                  _StatCardSkeleton(),
                ],
              ),
              const SizedBox(height: 20),
              for (var i = 0; i < _kSkeletonFloorTiles; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _FloorTileSkeleton(isManager: isManager),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SearchFieldSkeleton extends StatelessWidget {
  const _SearchFieldSkeleton();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        border: Border.all(color: theme.dividerColor),
        borderRadius: BorderRadius.circular(12),
        color: theme.colorScheme.surface,
      ),
      child: Row(
        children: [
          Icon(Icons.search, size: 16, color: theme.colorScheme.outline),
          const SizedBox(width: 8),
          const Expanded(child: ShimmerBox(height: 14, borderRadius: 4)),
        ],
      ),
    );
  }
}

/// Mirrors _StatCard: AppCard, mainAxisAlignment.center, uppercase
/// label line + big value line.
class _StatCardSkeleton extends StatelessWidget {
  const _StatCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          ShimmerBox(width: 60, height: 11, borderRadius: 4),
          SizedBox(height: 8),
          ShimmerBox(width: 40, height: 26, borderRadius: 4),
        ],
      ),
    );
  }
}

/// Mirrors _FloorTile: AppCard, name row (with delete icon slot for
/// managers + chevron icon slot always), then a Wrap of two pill chips
/// (matches _Chip's 10h/5v padding + fully rounded border).
///
/// The delete/chevron icons here are wrapped in 48x48 boxes because the
/// real _FloorTile uses plain IconButton with no tapTargetSize override
/// — Material's default padded tap target reserves 48x48 regardless of
/// the icon's visual size, which is what makes the real card taller
/// than a naive icon-sized placeholder.
class _FloorTileSkeleton extends StatelessWidget {
  const _FloorTileSkeleton({required this.isManager});
  final bool isManager;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: ShimmerBox(width: 110, height: 16, borderRadius: 4),
              ),
              if (isManager) _iconSlotSkeleton(size: 18),
              _iconSlotSkeleton(size: 20),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _chipSkeleton(width: 64),
              const SizedBox(width: 8),
              _chipSkeleton(width: 52),
            ],
          ),
        ],
      ),
    );
  }

  Widget _iconSlotSkeleton({required double size}) {
    return SizedBox(
      width: 48,
      height: 48,
      child: Center(
        child: ShimmerBox(width: size, height: size, borderRadius: 4),
      ),
    );
  }

  Widget _chipSkeleton({required double width}) {
    return Builder(
      builder: (context) {
        final theme = Theme.of(context);
        return Container(
          height: 24,
          width: width,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            border: Border.all(color: theme.dividerColor),
            borderRadius: BorderRadius.circular(999),
          ),
          child: const ShimmerBox(height: 12, borderRadius: 6),
        );
      },
    );
  }
}
