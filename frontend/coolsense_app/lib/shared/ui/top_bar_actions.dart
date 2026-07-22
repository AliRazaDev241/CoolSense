// shared/ui/top_bar_actions.dart
import 'package:flutter/foundation.dart';

/// Lets any screen embedded in the shell register a trailing "+" action
/// on the persistent CoolSenseTopBar, without each screen owning its own
/// Scaffold/AppBar. Screens set this in initState and clear it in dispose.
class TopBarActionsController extends ChangeNotifier {
  VoidCallback? _onAddTap;
  VoidCallback? get onAddTap => _onAddTap;

  void setAddAction(VoidCallback? action) {
    _onAddTap = action;
    notifyListeners();
  }

  void clear() => setAddAction(null);
}