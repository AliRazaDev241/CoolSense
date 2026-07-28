import 'package:flutter/material.dart';
import '../../core/constants/constants.dart';

/// Building-context tabs (manager/member). Mirrors App.tsx's Screen ids:
/// 'dashboard' | 'building-stats' | 'floor' | 'schedule-manager' | 'member-manager'
enum AppTab { dashboard, stats, floor, schedule, members }

/// Admin-context tabs — a completely separate set, not a filtered subset
/// of AppTab, since admins have no building at all (see
/// AuthProvider.skipsBuildingContext).
enum AdminTab { technicians, devices, logs, firmware }
class NavItem<T> {
  const NavItem({
    required this.tab,
    required this.label,
    required this.icon,
    this.managerOnly = false,
  });

  final T tab;
  final String label;
  final IconData icon;

  /// Per your spec: Members can view Floor/Members/Schedule (read-only,
  /// enforced inside those pages, not here) but Stats is manager-tier
  /// only end-to-end — so it's the only tab actually hidden for members.
  final bool managerOnly;
}

const List<NavItem<AppTab>> kBuildingNavItems = [
  NavItem(tab: AppTab.dashboard, label: 'Dashboard', icon: Icons.dashboard_outlined),
  NavItem(tab: AppTab.stats, label: 'Stats', icon: Icons.apartment_outlined, managerOnly: true),
  NavItem(tab: AppTab.floor, label: 'Floor', icon: Icons.layers_outlined),
  NavItem(tab: AppTab.schedule, label: 'Schedule', icon: Icons.calendar_month_outlined),
  NavItem(tab: AppTab.members, label: 'Members', icon: Icons.people_outline),
];

const List<NavItem<AdminTab>> kAdminNavItems = [
  NavItem(tab: AdminTab.technicians, label: 'Technician', icon: Icons.engineering_outlined),
  NavItem(tab: AdminTab.devices, label: 'Analytics', icon: Icons.bar_chart_outlined),
  NavItem(tab: AdminTab.logs, label: 'Logs', icon: Icons.receipt_long_outlined),
  NavItem(tab: AdminTab.firmware, label: 'Firmware', icon: Icons.memory_outlined),
];

/// Building-context nav for managers/members.
/// Usage: `CoolSenseBottomNav(active: AppTab.dashboard, isManager: context.watch<AuthProvider>().isManager, onNav: (tab) => ...)`
class CoolSenseBottomNav extends StatelessWidget {
  const CoolSenseBottomNav({
    super.key,
    required this.active,
    required this.onNav,
    required this.isManager,
  });

  final AppTab active;
  final ValueChanged<AppTab> onNav;
  final bool isManager;

  @override
  Widget build(BuildContext context) {
    final items = kBuildingNavItems.where((i) => !i.managerOnly || isManager).toList();
    return _NavBar<AppTab>(active: active, onNav: onNav, items: items);
  }
}

/// Admin-context nav — separate widget since admin's four tabs have
/// nothing in common with the building nav's five, and admins never
/// have a role/isManager value to filter by (see
/// AuthProvider.skipsBuildingContext).
/// Usage: `CoolSenseAdminBottomNav(active: AdminTab.technicians, onNav: (tab) => ...)`
class CoolSenseAdminBottomNav extends StatelessWidget {
  const CoolSenseAdminBottomNav({
    super.key,
    required this.active,
    required this.onNav,
  });

  final AdminTab active;
  final ValueChanged<AdminTab> onNav;

  @override
  Widget build(BuildContext context) {
    return _NavBar<AdminTab>(active: active, onNav: onNav, items: kAdminNavItems);
  }
}
/// Shared rendering logic for both nav bars — identical layout/styling,
/// only the tab type and item list differ.
class _NavBar<T> extends StatelessWidget {
  const _NavBar({
    required this.active,
    required this.onNav,
    required this.items,
  });

  final T active;
  final ValueChanged<T> onNav;
  final List<NavItem<T>> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activeColor = theme.bottomNavigationBarTheme.selectedItemColor!;
    final inactiveColor = theme.bottomNavigationBarTheme.unselectedItemColor!;                   
    return SafeArea(
      top: false, // only pad the bottom — keeps icons clear of the gesture bar
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        decoration: BoxDecoration(
          color: theme.bottomNavigationBarTheme.backgroundColor,
          border: Border(top: BorderSide(color: theme.dividerColor, width: 1)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: items.map((item) {
            final isActive = item.tab == active;
            return GestureDetector(
              onTap: () => onNav(item.tab),
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      item.icon,
                      size: 20,
                      color: isActive ? activeColor : inactiveColor,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.label,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                        color: isActive ? activeColor : inactiveColor,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}