import 'package:coolsense_app/shared/ui/menu_screen_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/domain/auth_provider.dart';
import '../../../shared/ui/bottom_nav.dart';
import '../../../shared/ui/building_side_bar.dart';
import '../../../shared/ui/top_bar.dart';
import '../../dashboard/presentation/dashboard_screen.dart';
import '../../dashboard/presentation/add_group_screen.dart';
import '../../members/presentation/member_screen.dart';
import '../../stats/presentation/stats_screen.dart';
import '../../schedule/presentation/schedule_list_screen.dart';
import '../../floors/presentation/floor_screen.dart';
import '../../../shared/ui/top_bar_actions.dart';
import '../../../shared/ui/shell_tab_controller.dart';
import '../../notifications/presentation/notifications_screen.dart';
import '../../notifications/domain/notifications_provider.dart';

/// Wraps every bottom-nav destination in the same chrome (top bar,
/// bottom nav, sidebar drawer) and swaps just the body by active tab.
/// This is what AuthGate hands off to once auth+onboarding are both
/// satisfied — the single entry point for  "logged in, in a building."
///
/// Floor/Schedule/Members tabs are placeholders until their own
/// features/* are built — only Dashboard is real for now.
///
/// Active tab now lives in ShellTabController (app-level ChangeNotifier)
/// instead of local State, so pushed routes (e.g. AcDevicesScreen's
/// remote button) can switch tabs before popping back here.
class DashboardShell extends StatelessWidget {
  const DashboardShell({super.key});

  static const _titles = {
    AppTab.dashboard: 'Dashboard',
    AppTab.stats: 'Building Statistics',
    AppTab.floor: 'Floor Manager',
    AppTab.schedule: 'Schedule Manager',
    AppTab.members: 'Members',
  };

  Widget _buildBody(
    BuildContext context,
    AppTab activeTab,
    bool isManager,
    int buildingId,
  ) {
    switch (activeTab) {
      case AppTab.dashboard:
        return DashboardScreen(
          onAddGroup: () {
            Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const AddGroupScreen()));
          },
        );
      case AppTab.stats:
        return const StatsScreen();
      case AppTab.floor:
        return FloorScreen(buildingId: buildingId);
      case AppTab.schedule:
        return const ScheduleListScreen();
      case AppTab.members:
        return const MembersScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isManager = auth.isManager;
    final buildingId = auth
        .activeBuildingId!; // non-null: shell only reached once hasActiveBuilding is true
    final topBarActions = context.watch<TopBarActionsController>();
    final shellTab = context.watch<ShellTabController>();
    final activeTab = shellTab.activeTab;
    final unreadCount = context.watch<NotificationsProvider>().unreadCount;

    if (activeTab == AppTab.stats && !isManager) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        context.read<ShellTabController>().setTab(AppTab.dashboard);
      });
    }

    return Scaffold(
      appBar: CoolSenseTopBar(
        title: _titles[activeTab]!,
        onAddTap: topBarActions.onAddTap,
        onMenuTap: () =>
            Navigator.of(context).push(menuFadeRoute(const BuildingSideBar())),
        unreadCount: unreadCount,
        onNotificationsTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const NotificationsScreen()),
        ),
      ),
      body: _buildBody(context, activeTab, isManager, buildingId),
      bottomNavigationBar: CoolSenseBottomNav(
        active: activeTab,
        isManager: isManager,
        onNav: (tab) {
          if (tab == activeTab)
            return; // no-op: prevents clearing an action nothing will re-set
          context.read<TopBarActionsController>().clear();
          context.read<ShellTabController>().setTab(tab);
        },
      ),
    );
  }
}
