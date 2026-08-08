import 'package:flutter/foundation.dart';
import 'bottom_nav.dart';

/// Lets pushed routes tell DashboardShell which bottom-nav tab to show
/// once they pop back to it — mirrors TopBarActionsController's pattern
/// of a shared ChangeNotifier the shell watches. Currently only used to
/// jump to the Dashboard tab from AcDevicesScreen's remote button, but
/// kept generic (any AppTab) rather than a single bool flag.
class ShellTabController extends ChangeNotifier {
  AppTab _activeTab = AppTab.dashboard;

  AppTab get activeTab => _activeTab;

  void setTab(AppTab tab) {
    if (_activeTab == tab) return;
    _activeTab = tab;
    notifyListeners();
  }
}
