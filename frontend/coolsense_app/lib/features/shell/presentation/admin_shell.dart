import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../shared/ui/bottom_nav.dart';
import '../../../shared/ui/admin_side_bar.dart';
import '../../../shared/ui/menu_screen_scaffold.dart';
import '../../../shared/ui/top_bar.dart';
import '../../../shared/ui/top_bar_actions.dart';
import '../../analytics/presentation/analytics_screen.dart';
import '../../technician/presentation/technician_list_screen.dart';
import '../../logs/presentation/logs_screen.dart';
import '../../notifications/presentation/notifications_screen.dart';
import '../../notifications/domain/notifications_provider.dart';

/// Admin equivalent of BuildingShell: wraps every admin bottom-nav
/// destination in the same chrome (top bar, bottom nav, sidebar) and
/// swaps just the body by active tab.
///
/// This is what AuthGate hands off to when auth.isAdmin is true — admins
/// have no building context (see AuthProvider.skipsBuildingContext), so
/// unlike BuildingShell there's no isManager guard/role logic needed here.
///
/// Reads TopBarActionsController so a tab body (e.g. TechnicianListScreen)
/// can register a "+" action on the persistent top bar without owning
/// its own AppBar — see shared/ui/top_bar_actions.dart.

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  AdminTab _activeTab = AdminTab.technicians;

  static const _titles = {
    AdminTab.technicians: 'Technicians',
    AdminTab.devices: 'Analytics',
    AdminTab.logs: 'Logs',
    AdminTab.firmware: 'Firmware',
  };

  Widget _buildBody() {
    switch (_activeTab) {
      case AdminTab.technicians:
        return const TechnicianListScreen();
      case AdminTab.devices:
        return const AnalyticsScreen();
      case AdminTab.logs:
        return const LogsScreen();
      case AdminTab.firmware:
        return const _ComingSoon(label: 'Firmware');
    }
  }

  void _onNav(AdminTab tab) {
    context.read<TopBarActionsController>().clear();
    setState(() => _activeTab = tab);
  }

  @override
  Widget build(BuildContext context) {
    final topBarActions = context.watch<TopBarActionsController>();
    final unreadCount = context.watch<NotificationsProvider>().unreadCount;

    return Scaffold(
      appBar: CoolSenseTopBar(
        title: _titles[_activeTab]!,
        onAddTap: topBarActions.onAddTap,
        onMenuTap: () =>
            Navigator.of(context).push(menuFadeRoute(const AdminSideBar())),
        unreadCount: unreadCount,
        onNotificationsTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const NotificationsScreen()),
        ),
      ),
      body: _buildBody(),
      bottomNavigationBar: CoolSenseAdminBottomNav(
        active: _activeTab,
        onNav: _onNav,
      ),
    );
  }
}

class _ComingSoon extends StatelessWidget {
  const _ComingSoon({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        '$label — coming soon',
        style: Theme.of(context).textTheme.bodyLarge,
      ),
    );
  }
}
