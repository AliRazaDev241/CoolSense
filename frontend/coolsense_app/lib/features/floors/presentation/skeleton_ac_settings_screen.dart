// features/floor/presentation/skeleton_ac_settings_screen.dart
//
// Loading placeholder for AcSettingsScreen. Both _loadSettings and
// _loadBrands run concurrently on init, so this covers the combined
// loading window: the Device Name / Brand / Model edit card, the
// read-only info card (Room/Temp/Mode/Fan/Swing/Eco — always exactly 6
// rows, not a guess, since AcSettingsScreen always renders all six
// regardless of data), and the Save button.
//
// This screen owns its own Scaffold/AppBar (pushed route), so the
// skeleton mirrors that too rather than being a body-only widget.

import 'package:flutter/material.dart';

import '../../../shared/ui/card.dart';
import '../../../shared/ui/shimmer_box.dart';

class SkeletonAcSettingsScreen extends StatelessWidget {
  const SkeletonAcSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AC Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        physics: const NeverScrollableScrollPhysics(),
        children: [
          const _EditCardSkeleton(),
          const SizedBox(height: 16),
          const _InfoCardSkeleton(),
          const SizedBox(height: 16),
          const _SaveButtonSkeleton(),
        ],
      ),
    );
  }
}

/// Mirrors the top AppCard: Device Name TextField, Brand dropdown
/// (DropdownMenu, 48px tall), Model TextField — all bordered inputs at
/// the standard 48px input height used elsewhere in the app.
class _EditCardSkeleton extends StatelessWidget {
  const _EditCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _fieldSkeleton(),
          const SizedBox(height: 12),
          _fieldSkeleton(),
          const SizedBox(height: 12),
          _fieldSkeleton(),
        ],
      ),
    );
  }

  Widget _fieldSkeleton() {
    return Builder(
      builder: (context) {
        final theme = Theme.of(context);
        return Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            border: Border.all(color: theme.dividerColor),
            borderRadius: BorderRadius.circular(4),
          ),
          alignment: Alignment.centerLeft,
          child: const ShimmerBox(width: 90, height: 14, borderRadius: 4),
        );
      },
    );
  }
}

/// Mirrors the bottom AppCard: exactly 6 _InfoRow-shaped lines (Room,
/// Current Temperature, Mode, Fan Speed, Swing, Eco Mode), each with a
/// label placeholder on the left and a value placeholder on the right,
/// vertical:8 padding to match _InfoRow exactly.
class _InfoCardSkeleton extends StatelessWidget {
  const _InfoCardSkeleton();

  static const _labelWidths = [40.0, 130.0, 42.0, 68.0, 42.0, 64.0];
  static const _valueWidths = [70.0, 40.0, 44.0, 40.0, 28.0, 28.0];

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        children: [
          for (var i = 0; i < 6; i++)
            _infoRowSkeleton(
              labelWidth: _labelWidths[i],
              valueWidth: _valueWidths[i],
            ),
        ],
      ),
    );
  }

  Widget _infoRowSkeleton({
    required double labelWidth,
    required double valueWidth,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          ShimmerBox(width: labelWidth, height: 12, borderRadius: 4),
          ShimmerBox(width: valueWidth, height: 14, borderRadius: 4),
        ],
      ),
    );
  }
}

/// Mirrors the full-width ElevatedButton Save action. Standard Material
/// ElevatedButton default height is ~40-48px depending on theme; matched
/// at 44 as a middle estimate.
class _SaveButtonSkeleton extends StatelessWidget {
  const _SaveButtonSkeleton();

  @override
  Widget build(BuildContext context) {
    return Builder(
      builder: (context) {
        final theme = Theme.of(context);
        return Container(
          height: 44,
          width: double.infinity,
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(8),
          ),
          alignment: Alignment.center,
          child: const ShimmerBox(width: 48, height: 13, borderRadius: 4),
        );
      },
    );
  }
}
