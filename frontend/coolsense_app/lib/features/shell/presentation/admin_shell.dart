import 'package:flutter/material.dart';

import '../../../shared/ui/bottom_nav.dart';
import '../../../shared/ui/side_bar.dart';
import '../../../shared/ui/top_bar.dart';

/// Admin equivalent of BuildingShell: wraps every admin bottom-nav
/// destination in the same chrome (top bar, bottom nav, sidebar) and
/// swaps just the body by active tab.
///
/// This is what AuthGate hands off to when auth.isAdmin is true — admins
/// have no building context (see AuthProvider.skipsBuildingContext), so
/// unlike BuildingShell there's no isManager guard/role logic needed here.
///
/// All four tabs are placeholders until features/admin/* is built.
class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  AdminTab _activeTab = AdminTab.technicians;

  static const _titles = {
    AdminTab.technicians: 'Technicians',
    AdminTab.devices: 'Devices',
    AdminTab.logs: 'Logs',
    AdminTab.firmware: 'Firmware',
  };

  Widget _buildBody() {
    switch (_activeTab) {
      case AdminTab.technicians:
        return const _ComingSoon(label: 'Technicians');
      case AdminTab.devices:
        return const _ComingSoon(label: 'Devices');
      case AdminTab.logs:
        return const _ComingSoon(label: 'Logs');
      case AdminTab.firmware:
        return const _ComingSoon(label: 'Firmware');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CoolSenseTopBar(title: _titles[_activeTab]!),
      drawer: const AppSidebar(),
      body: _buildBody(),
      bottomNavigationBar: CoolSenseAdminBottomNav(
        active: _activeTab,
        onNav: (tab) => setState(() => _activeTab = tab),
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