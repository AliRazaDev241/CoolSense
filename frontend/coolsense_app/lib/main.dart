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
import 'shared/ui/loading_lottie.dart';
import 'features/notifications/data/notifications_service.dart';
import 'features/notifications/domain/notifications_provider.dart';
import 'features/notifications/data/notification_preferences_service.dart';
import 'features/notifications/domain/notification_preferences_provider.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'features/notifications/data/push_token_service.dart';
import 'core/push/push_notification_manager.dart';
// void main() {
//   runApp(const CoolSenseApp());
// }

//newly added for firebase configuration
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
final deepLinkService = DeepLinkService();
String? pendingResetToken;
// void main() {
//   runApp(CoolSenseApp(deepLinkService: deepLinkService));
// }

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  runApp(CoolSenseApp(deepLinkService: deepLinkService));
}

// class CoolSenseApp extends StatelessWidget {
//   const CoolSenseApp({super.key});

//   @override
// Widget build(BuildContext context) {

class CoolSenseApp extends StatefulWidget {
  final DeepLinkService deepLinkService;

  const CoolSenseApp({super.key, required this.deepLinkService});

  @override
  State<CoolSenseApp> createState() => _CoolSenseAppState();
}

class _CoolSenseAppState extends State<CoolSenseApp> {
  // @override
  // void initState() {
  //   super.initState();

  //   widget.deepLinkService.init(
  //     onResetPassword: (token) {

  //       Future.delayed(
  //         Duration.zero,
  //         () {

  //           Navigator.of(context).push(
  //             MaterialPageRoute(
  //               builder: (_) => ResetPasswordScreen(
  //                 token: token,
  //               ),
  //             ),
  //           );

  //         },
  //       );

  //     },
  //   );

  // }
  // @override
  // void initState() {
  //   super.initState();

  //   widget.deepLinkService.init(
  //     onResetPassword: (token) {

  //       navigatorKey.currentState?.push(
  //         MaterialPageRoute(
  //           builder: (_) => ResetPasswordScreen(
  //             token: token,
  //           ),
  //         ),
  //       );

  //     },
  //   );
  // }

  //new added earlier was workingggg

  // @override
  // void initState() {
  //   super.initState();

  //   widget.deepLinkService.init(
  //     onResetPassword: (token) {

  //       Future.delayed(
  //         const Duration(milliseconds: 500),
  //         () {

  //           navigatorKey.currentState?.push(
  //             MaterialPageRoute(
  //               builder: (_) => ResetPasswordScreen(
  //                 token: token,
  //               ),
  //             ),
  //           );

  //         },
  //       );

  //     },
  //   );
  // }

  //one last change
  // @override
  // void initState() {
  //   super.initState();

  //   widget.deepLinkService.init(
  //     onResetPassword: (token) {

  //       WidgetsBinding.instance.addPostFrameCallback((_) {

  //         navigatorKey.currentState?.push(
  //           MaterialPageRoute(
  //             builder: (_) => ResetPasswordScreen(
  //               token: token,
  //             ),
  //           ),
  //         );

  //       });

  //     },
  //   );
  // }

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
        Provider<PushTokenService>(
          create: (ctx) => PushTokenService(ctx.read<ApiClient>()),
        ),
        Provider<PushNotificationManager>(
          create: (ctx) => PushNotificationManager(
            pushTokenService: ctx.read<PushTokenService>(),
            notificationsProvider: ctx.read<NotificationsProvider>(),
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
        // ChangeNotifierProvider<AuthProvider>(
        //   create: (context) {
        //     final authProvider = AuthProvider(
        //       authService: context.read<AuthService>(),
        //       buildingApi: context.read<BuildingApi>(),
        //       jwtStorage: context.read<JwtStorage>(),
        //     );
        //     context.read<ApiClient>().onUnauthorized = authProvider.logout;
        //     authProvider.restoreSession();
        //     return authProvider;
        //   },
        // ),
        ChangeNotifierProvider<AuthProvider>(
          create: (context) {
            final authProvider = AuthProvider(
              authService: context.read<AuthService>(),
              buildingApi: context.read<BuildingApi>(),
              jwtStorage: context.read<JwtStorage>(),
            );

            context.read<ApiClient>().onUnauthorized = authProvider.logout;

            Future.microtask(() async {
              await authProvider.restoreSession();
              if (authProvider.isAuthenticated) {
                context.read<NotificationsProvider>().load();
                context.read<PushNotificationManager>().init();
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
          //           return MaterialApp(
          //   navigatorKey: navigatorKey,
          //   title: 'CoolSense',
          //   debugShowCheckedModeBanner: false,
          //   theme: themeController.themeData,
          //   home: const AuthGate(),
          // );
          // return MaterialApp(
          //   navigatorKey: navigatorKey,
          //   title: 'CoolSense',
          //   debugShowCheckedModeBanner: false,
          //   theme: themeController.themeData,

          //   home: const AuthGate(),
          // );
          return MaterialApp(
            navigatorKey: navigatorKey,
            // title: 'CoolSense',
            debugShowCheckedModeBanner: false,
            theme: themeController.themeData,
            home: const AuthGate(),
          );
          // return MaterialApp(
          //   title: 'CoolSense',
          //   debugShowCheckedModeBanner: false,
          //   theme: themeController.themeData,
          //   home: const AuthGate(),
          // );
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
/// authenticated + onboarded + active building -> the dashboard shell
/// (top bar + bottom nav + sidebar).
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  static const _minSplashDuration = Duration(milliseconds: 450);

  DateTime? _splashShownAt;
  bool _holdingPastMinimum = false;
  bool _pushInitiated = false;

  void _maybeInitPush(AuthProvider auth) {
    if (auth.status == AuthStatus.authenticated && !_pushInitiated) {
      _pushInitiated = true;
      context.read<PushNotificationManager>().init();
    } else if (auth.status != AuthStatus.authenticated) {
      _pushInitiated = false;
    }
  }

  bool _wantsSplash(AuthProvider auth) {
    switch (auth.status) {
      case AuthStatus.unknown:
        return true;
      case AuthStatus.unauthenticated:
        return false;
      case AuthStatus.authenticated:
        if (auth.isAdmin || auth.isTechnician) return false;
        if (auth.needsOnboarding) return false;
        if (!auth.hasActiveBuilding) return auth.isLoading;
        return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    _maybeInitPush(auth);
    final wantsSplash = _wantsSplash(auth);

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
    return const Scaffold(body: LoadingLottie());
  }
}
