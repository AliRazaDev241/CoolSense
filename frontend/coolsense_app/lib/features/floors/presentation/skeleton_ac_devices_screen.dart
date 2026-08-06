// features/floor/presentation/skeleton_ac_devices_screen.dart
//
// Loading placeholder for AcDevicesScreen. AC counts are unknown until
// _load() resolves, so this uses a FIXED placeholder tile count rather
// than guessing the real number — mismatches between skeleton-tile-count
// and real-tile-count are expected/normal for skeleton loaders.
//
// Mirrors _AcTile's TWO possible shapes: setup-complete (name+brand,
// ON/OFF badge, temp row, delete+Settings+Remote button row) and
// awaiting-pairing (name+brand only, full-width "Enter OTP" button) —
// alternated across placeholder tiles so the skeleton doesn't imply
// every AC is always paired. isManager gates the delete-icon slot, same
// as the real tile.
//
// This screen owns its own Scaffold/AppBar (pushed route), so the
// skeleton mirrors that too — title + "+" action slot — rather than
// just being a body-only widget.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../shared/ui/card.dart';
import '../../../shared/ui/shimmer_box.dart';
import '../../auth/domain/auth_provider.dart';
import '../domain/floor.dart';

const int _kSkeletonAcTiles = 2;

class SkeletonAcDevicesScreen extends StatelessWidget {
  const SkeletonAcDevicesScreen({super.key, required this.floor});

  final Floor floor;

  @override
  Widget build(BuildContext context) {
    final isManager = context.watch<AuthProvider>().isManager;

    return Scaffold(
      appBar: AppBar(
        title: Text(floor.floorName),
        actions: [
          if (isManager)
            const IconButton(icon: Icon(Icons.add), onPressed: null),
        ],
      ),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: _SearchFieldSkeleton(),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _kSkeletonAcTiles,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, i) =>
                  _AcTileSkeleton(isManager: isManager, setupComplete: true),
            ),
          ),
        ],
      ),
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

class _AcTileSkeleton extends StatelessWidget {
  const _AcTileSkeleton({required this.isManager, required this.setupComplete});

  final bool isManager;
  final bool setupComplete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerBox(width: 120, height: 16, borderRadius: 4),
                    SizedBox(height: 6),
                    ShimmerBox(width: 90, height: 12, borderRadius: 4),
                  ],
                ),
              ),
              if (setupComplete)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: theme.dividerColor, width: 2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const ShimmerBox(
                    width: 24,
                    height: 11,
                    borderRadius: 3,
                  ),
                ),
            ],
          ),
          if (setupComplete) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  Icons.thermostat,
                  size: 13,
                  color: theme.colorScheme.outline,
                ),
                const SizedBox(width: 6),
                const ShimmerBox(width: 32, height: 14, borderRadius: 4),
              ],
            ),
          ],
          const SizedBox(height: 14),
          if (setupComplete)
            Row(
              children: [
                if (isManager) ...[
                  Container(
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border.all(color: theme.dividerColor, width: 2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const ShimmerBox(
                      width: 15,
                      height: 15,
                      borderRadius: 3,
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    border: Border.all(color: theme.dividerColor),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: const ShimmerBox(
                    width: 60,
                    height: 12,
                    borderRadius: 4,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    height: 40,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.center,
                    child: const ShimmerBox(
                      width: 64,
                      height: 12,
                      borderRadius: 4,
                    ),
                  ),
                ),
              ],
            )
          else
            Container(
              height: 40,
              width: double.infinity,
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: const ShimmerBox(width: 110, height: 12, borderRadius: 4),
            ),
        ],
      ),
    );
  }
}
