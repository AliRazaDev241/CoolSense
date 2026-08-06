// features/members/presentation/skeleton_member_screen.dart
//
// Loading placeholder for MembersScreen. Member counts are unknown until
// _load() resolves, so this deliberately uses a FIXED placeholder row
// count rather than trying to guess the real number — mismatches
// between skeleton-row-count and real-row-count are expected/normal for
// skeleton loaders. isManager is already resolved via AuthProvider before
// this screen mounts, so the invite-card + button skeletons can be
// shown/hidden correctly (not guessed).
//
// Row/card heights are pinned with minHeight so they match the real
// rows (which get their height from vertical padding + real text, not
// from a thin shimmer bar's intrinsic size). Section gaps are widened
// so it doesn't read as clumped.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../shared/ui/shimmer_box.dart';
import '../../auth/domain/auth_provider.dart';

const int _kSkeletonMemberRows = 4;

class SkeletonMembersScreen extends StatelessWidget {
  const SkeletonMembersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isManager = context.watch<AuthProvider>().isManager;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      physics: const NeverScrollableScrollPhysics(),
      children: [
        const _SearchFieldSkeleton(),
        const SizedBox(height: 20),
        if (isManager) ...[
          const _InviteCardSkeleton(),
          const SizedBox(height: 12),
          const _GenerateInviteButtonSkeleton(),
          const SizedBox(height: 20),
        ],
        const _SectionLabelSkeleton(width: 70),
        const SizedBox(height: 10),
        const _MemberListCardSkeleton(rows: 1), // manager: always exactly 1
        const SizedBox(height: 24),
        const _SectionLabelSkeleton(width: 78),
        const SizedBox(height: 10),
        const _MemberListCardSkeleton(rows: _kSkeletonMemberRows),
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
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        border: Border.all(color: theme.dividerColor),
        borderRadius: BorderRadius.circular(12),
        color: theme.colorScheme.surface,
      ),
      child: Row(
        children: [
          Icon(Icons.search, size: 18, color: theme.colorScheme.outline),
          const SizedBox(width: 8),
          const Expanded(child: ShimmerBox(height: 14, borderRadius: 4)),
        ],
      ),
    );
  }
}

class _SectionLabelSkeleton extends StatelessWidget {
  const _SectionLabelSkeleton({required this.width});
  final double width;

  @override
  Widget build(BuildContext context) {
    return ShimmerBox(width: width, height: 11, borderRadius: 4);
  }
}

/// Mirrors the "Generate New Invite Code" OutlinedButton.icon shown
/// below _ActiveInviteCard when the invite form isn't open — a
/// full-width 40px-tall bordered pill with an icon + label placeholder.
class _GenerateInviteButtonSkeleton extends StatelessWidget {
  const _GenerateInviteButtonSkeleton();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      height: 40,
      width: double.infinity,
      decoration: BoxDecoration(
        border: Border.all(color: theme.dividerColor),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          ShimmerBox(width: 18, height: 18, borderRadius: 4),
          SizedBox(width: 8),
          ShimmerBox(width: 150, height: 14, borderRadius: 4),
        ],
      ),
    );
  }
}

/// Mirrors _MemberListCard's bordered/clipped container + divided rows.
/// Each row is pinned to minHeight: 48 to match the real row's
/// vertical:12 padding + 16px text instead of collapsing to the shimmer
/// bar's own height.
class _MemberListCardSkeleton extends StatelessWidget {
  const _MemberListCardSkeleton({required this.rows});
  final int rows;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: theme.dividerColor),
        borderRadius: BorderRadius.circular(12),
        color: theme.colorScheme.surface,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < rows; i++)
            Column(
              children: [
                _memberRowSkeleton(),
                if (i != rows - 1)
                  Divider(height: 1, color: theme.dividerColor),
              ],
            ),
        ],
      ),
    );
  }

  Widget _memberRowSkeleton() {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: const [
            SizedBox(
              width: 140,
              child: ShimmerBox(height: 16, borderRadius: 4),
            ),
          ],
        ),
      ),
    );
  }
}

/// Mirrors _ActiveInviteCard's shape closely enough to reserve the right
/// footprint (label, code line + copy icon, tag row) without knowing
/// whether an invite actually exists yet. minHeight matches the real
/// card's all:16 padding + label(11) + gap(8) + code-row(22) + gap(4) +
/// tag-row(12).
class _InviteCardSkeleton extends StatelessWidget {
  const _InviteCardSkeleton();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 118),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(color: theme.dividerColor),
          borderRadius: BorderRadius.circular(12),
          color: theme.colorScheme.surface,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const ShimmerBox(width: 90, height: 11, borderRadius: 4),
            const SizedBox(height: 12),
            Row(
              children: const [
                Expanded(child: ShimmerBox(height: 26, borderRadius: 4)),
                SizedBox(width: 8),
                ShimmerBox(width: 18, height: 18, borderRadius: 4),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: const [
                ShimmerBox(width: 70, height: 12, borderRadius: 4),
                SizedBox(width: 12),
                ShimmerBox(width: 90, height: 12, borderRadius: 4),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
