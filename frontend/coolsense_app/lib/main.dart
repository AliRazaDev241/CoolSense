import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/network/api_client.dart';
import 'features/onboarding/data/building_api.dart';
import 'features/floors/data/floor_api.dart';
import 'features/floors/data/ac_api.dart';
import 'features/dashboard/data/ac_settings_api.dart';
import 'features/dashboard/data/group_api.dart';
import 'features/dashboard/data/dashboard_service.dart';
import 'features/dashboard/domain/dashboard_provider.dart';
import 'features/auth/domain/auth_provider.dart';
import 'features/auth/data/auth_service.dart';
import 'features/auth/data/jwt_storage.dart';
import 'core/theme/theme_controller.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/shell/presentation/building_shell.dart';
import 'features/shell/presentation/admin_shell.dart';
import 'features/shell/presentation/technician_shell.dart';
import 'shared/ui/shell_tab_controller.dart';
import 'features/onboarding/presentation/building_selection_screen.dart';
import 'features/members/data/member_api.dart';
import 'features/schedule/data/schedule_api.dart';
import 'features/stats/data/stats_api.dart';
import 'shared/ui/top_bar_actions.dart';
import 'features/technician/data/technician_service.dart';
import 'features/technician/domain/technician_provider.dart';
import 'features/analytics/data/analytics_service.dart';
import 'features/analytics/domain/analytics_provider.dart';
import 'features/logs/data/logs_service.dart';
import 'features/logs/domain/logs_provider.dart';
import 'features/floors/data/brand_api.dart';
import 'core/deep_link/deep_link_service.dart';
import 'features/auth/presentation/reset_password_screen.dart';
import 'shared/ui/loading_icon.dart';
import 'shared/ui/loading_bar.dart';
import 'features/notifications/data/notifications_service.dart';
import 'features/notifications/domain/notifications_provider.dart';
import 'features/notifications/data/notification_preferences_service.dart';
import 'features/notifications/domain/notification_preferences_provider.dart';

import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
final deepLinkService = DeepLinkService();
String? pendingResetToken;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await LoadingIcon.precache();
  await LoadingBar.precache();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(CoolSenseApp(deepLinkService: deepLinkService));
}

class CoolSenseApp extends StatefulWidget {
  final DeepLinkService deepLinkService;

  const CoolSenseApp({super.key, required this.deepLinkService});

  @override
  State<CoolSenseApp> createState() => _CoolSenseAppState();
}

class _CoolSenseAppState extends State<CoolSenseApp> {
  @override
  void initState() {
    super.initState();

    widget.deepLinkService.init(
      onResetPassword: (token) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          navigatorKey.currentState?.push(
            MaterialPageRoute(
              builder: (_) => ResetPasswordScreen(token: token),
            ),
          );
        });
      },
    );
  }

  @override
  void dispose() {
    widget.deepLinkService.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<JwtStorage>(create: (_) => JwtStorage()),
        Provider<ApiClient>(
          create: (context) =>
              ApiClient(jwtStorage: context.read<JwtStorage>()),
        ),
        Provider<AuthService>(
          create: (context) => AuthService(context.read<ApiClient>()),
        ),
        Provider<BuildingApi>(
          create: (context) => BuildingApi(context.read<ApiClient>()),
        ),
        Provider<FloorApi>(
          create: (context) => FloorApi(context.read<ApiClient>()),
        ),
        Provider<AcApi>(create: (context) => AcApi(context.read<ApiClient>())),
        Provider<GroupApi>(
          create: (context) => GroupApi(context.read<ApiClient>()),
        ),
        Provider<AcSettingsApi>(
          create: (context) => AcSettingsApi(context.read<ApiClient>()),
        ),
        Provider<DashboardService>(
          create: (context) => DashboardService(
            context.read<FloorApi>(),
            context.read<AcApi>(),
            context.read<AcSettingsApi>(),
            context.read<GroupApi>(),
          ),
        ),
        ChangeNotifierProvider<DashboardProvider>(
          create: (context) =>
              DashboardProvider(context.read<DashboardService>()),
        ),
        Provider<MemberApi>(
          create: (context) => MemberApi(context.read<ApiClient>()),
        ),
        Provider<StatsApi>(
          create: (context) => StatsApi(context.read<ApiClient>()),
        ),
        Provider<ScheduleApi>(
          create: (context) => ScheduleApi(context.read<ApiClient>()),
        ),
        Provider<NotificationsService>(
          create: (ctx) => NotificationsService(ctx.read<ApiClient>()),
        ),
        ChangeNotifierProvider<NotificationsProvider>(
          create: (ctx) => NotificationsProvider(
            notificationsService: ctx.read<NotificationsService>(),
          ),
        ),
        Provider<NotificationPreferencesService>(
          create: (ctx) =>
              NotificationPreferencesService(ctx.read<ApiClient>()),
        ),
        ChangeNotifierProvider<NotificationPreferencesProvider>(
          create: (ctx) => NotificationPreferencesProvider(
            notificationPreferencesService: ctx
                .read<NotificationPreferencesService>(),
          ),
        ),
        Provider<TechnicianService>(
          create: (ctx) => TechnicianService(ctx.read<ApiClient>()),
        ),
        Provider<BrandApi>(
          create: (context) => BrandApi(context.read<ApiClient>()),
        ),
        ChangeNotifierProvider<TechnicianProvider>(
          create: (ctx) => TechnicianProvider(
            technicianService: ctx.read<TechnicianService>(),
          ),
        ),
        Provider<LogsService>(
          create: (ctx) => LogsService(ctx.read<ApiClient>()),
        ),
        ChangeNotifierProvider<LogsProvider>(
          create: (ctx) => LogsProvider(logsService: ctx.read<LogsService>()),
        ),
        Provider<AnalyticsService>(
          create: (ctx) => AnalyticsService(ctx.read<ApiClient>()),
        ),
        ChangeNotifierProvider<AnalyticsProvider>(
          create: (ctx) =>
              AnalyticsProvider(analyticsService: ctx.read<AnalyticsService>()),
        ),
        ChangeNotifierProvider(create: (_) => ShellTabController()),

        ChangeNotifierProvider<AuthProvider>(
          create: (context) {
            final authProvider = AuthProvider(
              authService: context.read<AuthService>(),
              buildingApi: context.read<BuildingApi>(),
              jwtStorage: context.read<JwtStorage>(),
            );

            context.read<ApiClient>().onUnauthorized = authProvider.logout;

            // Reset DashboardProvider's cache on logout so a re-login —
            // even into the same building — doesn't show stale data
            // (AuthGate's preload guard would otherwise skip refetching).
            final dashboardProvider = context.read<DashboardProvider>();
            AuthStatus? lastStatus;
            authProvider.addListener(() {
              if (authProvider.status == AuthStatus.unauthenticated &&
                  lastStatus != AuthStatus.unauthenticated) {
                dashboardProvider.resetForLogout();
              }
              lastStatus = authProvider.status;
            });

            Future.microtask(() async {
              await authProvider.restoreSession();
              if (authProvider.isAuthenticated) {
                context.read<NotificationsProvider>().load();
              }
            });

            return authProvider;
          },
        ),
        ChangeNotifierProvider<ThemeController>(
          create: (_) => ThemeController()..restore(),
        ),
        ChangeNotifierProvider(create: (_) => TopBarActionsController()),
      ],
      child: Builder(
        builder: (context) {
          final themeController = context.watch<ThemeController>();
          return MaterialApp(
            navigatorKey: navigatorKey,
            debugShowCheckedModeBanner: false,
            theme: themeController.themeData,
            home: const AuthGate(),
          );
        },
      ),
    );
  }
}

/// Decides which top-level flow to show based on AuthProvider state:
/// unknown (restoring) -> splash, unauthenticated -> login,
/// authenticated + needsOnboarding -> onboarding,
/// authenticated + onboarded but resolution still in flight -> splash
/// (avoids flashing onboarding on every login/register — see isLoading
/// check below),
/// authenticated + onboarded + resolution finished + no building ->
/// onboarding (self-heal),
/// authenticated + onboarded + active building -> held on splash until
/// DashboardProvider's first load completes (manager/member only —
/// admin/technician skip building context entirely), then the
/// dashboard shell (top bar + bottom nav + sidebar).
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  static const _minSplashDuration = Duration(milliseconds: 450);

  DateTime? _splashShownAt;
  bool _holdingPastMinimum = false;
  int? _dashboardPreloadedFor;

  void _maybePreloadDashboard(AuthProvider auth) {
    if (!auth.hasActiveBuilding) return;
    final buildingId = auth.activeBuildingId!;
    if (_dashboardPreloadedFor == buildingId) return;
    _dashboardPreloadedFor = buildingId;
    // Fire-and-forget: DashboardProvider's own isLoading/hasLoadedOnce
    // drive the splash hold in _wantsSplash below. DashboardScreen's
    // own loadAll call becomes a no-op once this finishes.
    context.read<DashboardProvider>().loadAll(buildingId);
  }

  bool _wantsSplash(AuthProvider auth, DashboardProvider dashboard) {
    switch (auth.status) {
      case AuthStatus.unknown:
        return true;
      case AuthStatus.unauthenticated:
        return false;
      case AuthStatus.authenticated:
        if (auth.isAdmin || auth.isTechnician) return false;
        if (auth.needsOnboarding) return false;
        if (!auth.hasActiveBuilding) return auth.isLoading;
        // Manager/member with a resolved building: hold the splash
        // until the dashboard's first fetch lands, so DashboardShell
        // mounts with data already warm instead of showing its own
        // loading state right after the splash.
        return !dashboard.hasLoadedOnce || dashboard.isLoading;
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final dashboard = context.watch<DashboardProvider>();
    _maybePreloadDashboard(auth);
    final wantsSplash = _wantsSplash(auth, dashboard);

    if (wantsSplash) {
      _splashShownAt ??= DateTime.now();
      _holdingPastMinimum = false;
      return const _SplashScreen();
    }

    // Underlying state no longer wants the splash — but hold it if we
    // haven't shown it for the minimum window yet, so a fast-resolving
    // session/login doesn't flash it for one frame.
    if (_splashShownAt != null && !_holdingPastMinimum) {
      final remaining =
          _minSplashDuration - DateTime.now().difference(_splashShownAt!);
      if (remaining > Duration.zero) {
        _holdingPastMinimum = true;
        Future.delayed(remaining, () {
          if (mounted) setState(() => _splashShownAt = null);
        });
        return const _SplashScreen();
      }
      _splashShownAt = null;
    }
    if (_holdingPastMinimum) return const _SplashScreen();

    switch (auth.status) {
      case AuthStatus.unknown:
        return const _SplashScreen(); // unreachable — wantsSplash covers this
      case AuthStatus.unauthenticated:
        return const LoginScreen();
      case AuthStatus.authenticated:
        if (auth.isAdmin) return const AdminShell();
        if (auth.isTechnician) return const TechnicianShell();
        if (auth.needsOnboarding) return const BuildingSelectionScreen();
        if (!auth.hasActiveBuilding) return const BuildingSelectionScreen();
        return const DashboardShell();
    }
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    // AuthGate already owns the "when to stop showing splash" timing
    // (see _wantsSplash / _holdingPastMinimum) — this widget itself
    // gets unmounted directly by AuthGate rather than via LoadingGate,
    // so the bar just holds at its pending cap for as long as it's
    // mounted rather than ever calling finish.
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LoadingIcon(),
            SizedBox(height: 24),
            LoadingBar(isLoading: true),
          ],
        ),
      ),
    );
  }
}
