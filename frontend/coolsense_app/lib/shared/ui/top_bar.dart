import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/constants.dart';
import '../../core/theme/theme_controller.dart';

/// Matches App.tsx's TopBar exactly (56px height, hamburger-or-back on
/// the left, title, bell on the right) plus two additions per spec:
/// a moon/sun theme toggle, and the hamburger now opens a real Drawer
/// (shared/widgets/sidebar.dart) instead of doing nothing.
///
/// Usage: `Scaffold(appBar: CoolSenseTopBar(title: 'Dashboard'), drawer: const AppSidebar(), ...)`
class CoolSenseTopBar extends StatelessWidget implements PreferredSizeWidget {
  const CoolSenseTopBar({
    super.key,
    required this.title,
    this.showBack = false,
    this.onBack,
    this.onNotificationsTap,
    this.onAddTap, // optional trailing "+" action (e.g. Schedule Manager)
  });

  final String title;
  final bool showBack;
  final VoidCallback? onBack;
  final VoidCallback? onNotificationsTap;
  final VoidCallback? onAddTap;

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
          border: Border(bottom: BorderSide(color: theme.dividerColor, width: 1)),
        ),
        child: Row(
          children: [
            if (showBack)
              _IconBtn(icon: Icons.chevron_left, size: 24, onTap: onBack)
            else
              Builder(
                builder: (context) => _IconBtn(
                  icon: Icons.menu,
                  size: 22,
                  onTap: () => Scaffold.of(context).openDrawer(),
                ),
              ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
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
            _IconBtn(
              icon: Icons.notifications_outlined,
              size: 22,
              onTap: onNotificationsTap,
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