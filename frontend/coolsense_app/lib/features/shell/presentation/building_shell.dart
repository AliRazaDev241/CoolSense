import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/domain/auth_provider.dart';
import '../../../shared/ui/bottom_nav.dart';
import '../../../shared/ui/side_bar.dart';
import '../../../shared/ui/top_bar.dart';
import '../../dashboard/presentation/dashboard_screen.dart';
import '../../dashboard/presentation/add_group_screen.dart';
import '../../members/presentation/member_screen.dart';
import '../../stats/presentation/stats_screen.dart';
import '../../schedule/presentation/schedule_list_screen.dart';
import '../../floors/presentation/floor_screen.dart';
import '../../../shared/ui/top_bar_actions.dart';

/// Wraps every bottom-nav destination in the same chrome (top bar,
/// bottom nav, sidebar drawer) and swaps just the body by active tab.
/// This is what AuthGate hands off to once auth+onboarding are both
/// satisfied — the single entry point for  "logged in, in a building."
///
/// Floor/Schedule/Members tabs are placeholders until their own
/// features/* are built — only Dashboard is real for now.
class DashboardShell extends StatefulWidget {
  const DashboardShell({super.key});

  @override
  State<DashboardShell> createState() => _DashboardShellState();
}

class _DashboardShellState extends State<DashboardShell> {
  AppTab _activeTab = AppTab.dashboard;

  static const _titles = {
    AppTab.dashboard: 'Dashboard',
    AppTab.stats: 'Stats',
    AppTab.floor: 'Floors',
    AppTab.schedule: 'Schedules',
    AppTab.members: 'Members',
  };

  Widget _buildBody(bool isManager, int buildingId) {
    switch (_activeTab) {
      case AppTab.dashboard:
        return DashboardScreen(
          onAddGroup: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AddGroupScreen()),
            );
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
    final buildingId = auth.activeBuildingId!; // non-null: shell only reached once hasActiveBuilding is true
    final topBarActions = context.watch<TopBarActionsController>();

    if (_activeTab == AppTab.stats && !isManager) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _activeTab = AppTab.dashboard);
      });
    }

    return Scaffold(
      appBar: CoolSenseTopBar(
        title: _titles[_activeTab]!,
        onAddTap: topBarActions.onAddTap,
      ),
      drawer: const AppSidebar(),
      body: _buildBody(isManager, buildingId),
      bottomNavigationBar: CoolSenseBottomNav(
        active: _activeTab,
        isManager: isManager,
        onNav: (tab) {
          context.read<TopBarActionsController>().clear();
          setState(() => _activeTab = tab);
        },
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