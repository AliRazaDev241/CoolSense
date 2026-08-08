import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/constants.dart';
import '../../core/theme/theme_controller.dart';

/// Matches App.tsx's TopBar exactly (56px height, hamburger-or-back on
/// the left, title, bell on the right) plus additions per spec: a
/// moon/sun theme toggle, and an unread-count badge on the bell (pass
/// `unreadCount` — omit or leave 0 for no badge).
///
/// Usage: `Scaffold(appBar: CoolSenseTopBar(title: 'Dashboard', onMenuTap: ..., unreadCount: context.watch<NotificationsProvider>().unreadCount), ...)`
class CoolSenseTopBar extends StatelessWidget implements PreferredSizeWidget {
  const CoolSenseTopBar({
    super.key,
    required this.title,
    this.showBack = false,
    this.onBack,
    this.onNotificationsTap,
    this.onAddTap, // optional trailing "+" action (e.g. Schedule Manager)
    this.onMenuTap,
    this.unreadCount = 0,
  });

  final String title;
  final bool showBack;
  final VoidCallback? onBack;
  final VoidCallback? onNotificationsTap;
  final VoidCallback? onAddTap;
  final VoidCallback? onMenuTap;
  final int unreadCount;

  @override
  Size get preferredSize => const Size.fromHeight(AppSpacing.topBarHeight);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final themeController = context.watch<ThemeController>();

    return SafeArea(
      bottom: false,
      child: Container(
        height: AppSpacing.topBarHeight,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        decoration: BoxDecoration(
          color: theme.appBarTheme.backgroundColor,
          border: Border(
            bottom: BorderSide(color: theme.dividerColor, width: 1),
          ),
        ),
        child: Row(
          children: [
            if (showBack)
              _IconBtn(icon: Icons.chevron_left, size: 24, onTap: onBack)
            else
              _IconBtn(icon: Icons.menu, size: 22, onTap: onMenuTap),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (onAddTap != null) ...[
              _IconBtn(icon: Icons.add, size: 22, onTap: onAddTap),
              const SizedBox(width: AppSpacing.sm),
            ],
            _IconBtn(
              icon: themeController.isDark ? Icons.dark_mode : Icons.light_mode,
              size: 22,
              onTap: () => themeController.toggle(),
            ),
            const SizedBox(width: AppSpacing.sm),
            _BadgedIconBtn(
              icon: Icons.notifications_outlined,
              size: 22,
              onTap: onNotificationsTap,
              count: unreadCount,
            ),
          ],
        ),
      ),
    );
  }
}

class _IconBtn extends StatelessWidget {
  const _IconBtn({required this.icon, required this.size, this.onTap});

  final IconData icon;
  final double size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(icon, size: size),
      onPressed: onTap,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(),
      splashRadius: size,
    );
  }
}

/// Same as _IconBtn but with a small unread-count dot pinned to the
/// top-right corner when [count] > 0. Shows a plain dot for counts up
/// to 9, and "9+" beyond that so the badge never stretches wide enough
/// to overlap the title text next to it.
class _BadgedIconBtn extends StatelessWidget {
  const _BadgedIconBtn({
    required this.icon,
    required this.size,
    required this.count,
    this.onTap,
  });

  final IconData icon;
  final double size;
  final int count;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        _IconBtn(icon: icon, size: size, onTap: onTap),
        if (count > 0)
          Positioned(
            right: 2,
            top: 2,
            child: IgnorePointer(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                constraints: const BoxConstraints(minWidth: 14, minHeight: 14),
                decoration: BoxDecoration(
                  color: theme.colorScheme.error,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: theme.appBarTheme.backgroundColor ?? theme.colorScheme.surface,
                    width: 1.5,
                  ),
                ),
                child: Text(
                  count > 9 ? '9+' : '$count',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    height: 1.2,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}