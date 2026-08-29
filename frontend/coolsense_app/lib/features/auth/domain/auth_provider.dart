// This provider's fields are private but its constructor's named params
// must stay public for callers outside this file (main.dart), so an
// initializing formal isn't usable for _authService/_jwtStorage.
// ignore_for_file: prefer_initializing_formals

import 'package:flutter/foundation.dart';

import '../../onboarding/data/building_api.dart';
import 'user_models.dart';
import '../data/auth_service.dart';
import '../data/jwt_storage.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

/// Single source of truth for "who is logged in, are they onboarded,
/// which building is active, and what's their role there." Everything
/// UI-facing (bottom nav filtering, sidebar, page guards) reads from
/// this via Provider — nothing calls JwtStorage or AuthService directly
/// except this class.
class AuthProvider extends ChangeNotifier {
  AuthProvider({
    required AuthService authService,
    required BuildingApi buildingApi,
    required JwtStorage jwtStorage,
  }) : _authService = authService,
       _buildingApi = buildingApi,
       _jwtStorage = jwtStorage;

  final AuthService _authService;
  final BuildingApi _buildingApi;
  final JwtStorage _jwtStorage;

  AuthStatus status = AuthStatus.unknown;
  User? user;
  int? activeBuildingId;
  UserRole? role;
  int _loadingDepth = 0;
  bool get isLoading => _loadingDepth > 0;

  void _setLoading(bool loading) {
    final wasLoading = isLoading;
    if (loading) {
      _loadingDepth++;
    } else {
      if (_loadingDepth > 0) _loadingDepth--;
    }
    if (wasLoading != isLoading) {
      notifyListeners();
    }
  }

  String? errorMessage;
  String? email; // from GET /auth/me — User model itself has no email field

  /// Account-wide tier from GET /auth/me: 'admin' | 'technician' |
  /// 'manager' | 'member' | null (not yet resolved). Distinct from
  /// `role` (UserRole), which is the per-building tier/role_name pair —
  /// admins and technicians have a tier but no building, so they never
  /// populate `role`.
  String? tier;

  bool get isAuthenticated => status == AuthStatus.authenticated;
  bool get needsOnboarding =>
      isAuthenticated &&
      !skipsBuildingContext &&
      (user?.onboardingCompleted != true);
  bool get hasActiveBuilding => activeBuildingId != null && role != null;
  bool get isManager => role?.isManager ?? false;

  bool get isAdmin => tier == 'admin';
  bool get isTechnician => tier == 'technician';

  /// Admins and technicians are account-wide roles with no building
  /// membership — AuthGate should route them straight to their own shell
  /// instead of checking needsOnboarding/hasActiveBuilding.
  bool get skipsBuildingContext => isAdmin || isTechnician;

  /// Call once at app startup (e.g. in a splash/bootstrap screen) to
  /// restore a previous session from secure storage without hitting the
  /// network.
  Future<void> restoreSession() async {
    try {
      final token = await _jwtStorage.getToken();
      final storedUser = await _jwtStorage.getUser();

      if (token == null || storedUser == null) {
        status = AuthStatus.unauthenticated;
        notifyListeners();
        return;
      }

      user = storedUser;
      activeBuildingId = await _jwtStorage.getActiveBuildingId();
      role = await _jwtStorage.getRole();
      status = AuthStatus.authenticated;
      notifyListeners();

      await resolveSession();
    } catch (_) {
      status = AuthStatus.unauthenticated;
      notifyListeners();
    }
  }

  Future<bool> login({required String email, required String password}) =>
      _runAuthCall(() => _authService.login(email: email, password: password));

  Future<bool> googleSignIn(String idToken) =>
      _runAuthCall(() => _authService.googleSignIn(idToken: idToken));

  // Future<bool> register({
  //   required String username,
  //   required String email,
  //   required String password,
  //   required String confirmPassword,
  // }) => _runAuthCall(
  //   () => _authService.register(
  //     username: username,
  //     email: email,
  //     password: password,
  //     confirmPassword: confirmPassword,
  //   ),
  // );

  // Future<bool> _runAuthCall(Future<AuthResult> Function() call) async {
  Future<bool> register({
    required String username,
    required String email,
    required String password,
    required String confirmPassword,
  }) => _runAuthCall(
    () => _authService.register(
      username: username,
      email: email,
      password: password,
      confirmPassword: confirmPassword,
    ),
  );

  // -----------------------------
  // Forgot Password
  // -----------------------------

  // Future<bool> forgotPassword(String email) async {
  Future<bool> forgotPassword({required String email}) async {
    _setLoading(true);
    errorMessage = null;

    try {
      await _authService.forgotPassword(email: email);

      return true;
    } catch (e) {
      errorMessage = e.toString();
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // -----------------------------
  // Reset Password
  // -----------------------------

  Future<bool> resetPassword({
    required String token,
    required String newPassword,
  }) async {
    _setLoading(true);
    errorMessage = null;

    try {
      await _authService.resetPassword(token: token, newPassword: newPassword);

      return true;
    } catch (e) {
      errorMessage = e.toString();
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Future<bool> _runAuthCall(Future<AuthResult> Function() call) async {
  //     isLoading = true;
  //     errorMessage = null;
  //     notifyListeners();

  //     try {
  //       final result = await call();
  //       user = result.user;
  //       await _jwtStorage.saveToken(result.token);
  //       await _jwtStorage.saveUser(result.user);
  //       status = AuthStatus.authenticated;

  //       // resolveSession replaces the old buildingId-only branch here —
  //       // it handles admin/technician/manager/member/no-building in one
  //       // place via GET /auth/me, instead of only checking user.buildingId.
  //       await resolveSession();
  //       return true;
  //     } catch (e) {
  //       errorMessage = e.toString();
  //       status = AuthStatus.unauthenticated;
  //       return false;
  //     } finally {
  //       isLoading = false;
  //       notifyListeners();
  //     }
  //   }

  Future<bool> _runAuthCall(Future<AuthResult> Function() call) async {
    _setLoading(true);
    errorMessage = null;

    try {
      final result = await call();

      user = result.user;

      await _jwtStorage.saveToken(result.token);
      await _jwtStorage.saveUser(result.user);

      status = AuthStatus.authenticated;
      notifyListeners();

      await resolveSession();

      return true;
    } catch (e) {
      errorMessage = e.toString();
      status = AuthStatus.unauthenticated;
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Calls GET /auth/me and resolves what shell/flow the user belongs
  /// in: admin shell, technician shell, an existing building (fetch
  /// role), or onboarding (no tier, no building yet). Call after
  /// login/register succeeds, and again on restoreSession at app
  /// startup so tier changes made server-side are picked up.
  Future<void> resolveSession() async {
    _setLoading(true);

    try {
      final me = await _authService.getMe();
      tier = me.tier;
      email = me.email;

      if (me.tier == 'admin' || me.tier == 'technician') {
        // No building context needed — status + tier alone are enough
        // for AuthGate to route to the admin/technician shell.
        activeBuildingId = null;
        role = null;
        notifyListeners();
      } else if (me.buildingId != null) {
        await setActiveBuilding(me.buildingId!);
      } else {
        notifyListeners();
      }
    } catch (e) {
      errorMessage = e.toString();
      notifyListeners();
    } finally {
      _setLoading(false);
    }
  }

  /// Call after picking a building to make active when onboarding is
  /// already complete (e.g. resolveSession restoring an existing
  /// member/manager). For the create/join-building onboarding flows,
  /// use completeOnboarding() instead — it avoids a two-notify race.
  Future<bool> setActiveBuilding(int buildingId) async {
    _setLoading(true);
    errorMessage = null;

    try {
      final fetchedRole = await _buildingApi.fetchMyRole(buildingId);
      activeBuildingId = buildingId;
      role = fetchedRole;
      await _jwtStorage.saveActiveBuildingId(buildingId);
      await _jwtStorage.saveRole(fetchedRole);
      notifyListeners();
      return true;
    } catch (e) {
      errorMessage = e.toString();
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Call after onboarding (create/join building) succeeds. Does
  /// EVERYTHING atomically — marks onboarding complete, fetches/caches
  /// the role for the new building, and syncs `tier` — behind a single
  /// notifyListeners(). This replaces calling markOnboardingComplete()
  /// then setActiveBuilding() as two separate awaited calls: that left
  /// a real gap (setActiveBuilding does a network call) where AuthGate
  /// could rebuild with onboardingCompleted=true but
  /// activeBuildingId/role still null — which falls straight through
  /// to DashboardShell and crashes on `activeBuildingId!`.
  Future<bool> completeOnboarding(int buildingId) async {
    _setLoading(true);
    errorMessage = null;

    try {
      final fetchedRole = await _buildingApi.fetchMyRole(buildingId);

      activeBuildingId = buildingId;
      role = fetchedRole;
      // 'manager' | 'member' — same vocabulary /auth/me uses for tier on
      // building-scoped users, so this keeps tier in sync without a
      // second round trip to getMe().
      tier = fetchedRole.tier;
      if (user != null) {
        user = user!.copyWith(onboardingCompleted: true);
      }

      await _jwtStorage.saveActiveBuildingId(buildingId);
      await _jwtStorage.saveRole(fetchedRole);
      if (user != null) {
        await _jwtStorage.saveUser(user!);
      }
      notifyListeners();
      return true;
    } catch (e) {
      errorMessage = e.toString();
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Call right after building create/join succeeds — the backend flips
  /// onboarding_completed=true as a side effect of that call (see
  /// services/building.py), but our cached User won't reflect it until
  /// next login, so update it locally too.
  ///
  /// NOTE: superseded by completeOnboarding() for the create/join-building
  /// flows. Left in place in case anything else still calls it directly.
  Future<void> markOnboardingComplete() async {
    if (user == null) return;
    user = user!.copyWith(onboardingCompleted: true);
    await _jwtStorage.saveUser(user!);
    notifyListeners();
  }

  /// Called by ApiClient.onUnauthorized on any 401, and by an explicit
  /// logout button in the sidebar.
  Future<void> logout() async {
    await _jwtStorage.clearAll();
    user = null;
    activeBuildingId = null;
    role = null;
    tier = null;
    email = null;
    status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  Future<bool> updateUsername(String username) async {
    _setLoading(true);
    errorMessage = null;
    notifyListeners();

    try {
      final updatedUser = await _authService.updateUsername(username: username);
      user = updatedUser;
      await _jwtStorage.saveUser(updatedUser);
      return true;
    } catch (e) {
      errorMessage = e.toString();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> updatePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    _setLoading(true);
    errorMessage = null;
    notifyListeners();

    try {
      await _authService.updatePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
        confirmPassword: confirmPassword,
      );
      return true;
    } catch (e) {
      errorMessage = e.toString();
      return false;
    } finally {
      _setLoading(false);
    }
  }
}
