import 'package:flutter/material.dart';
import '../../features/splash/splash_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/blind_user_welcome_screen.dart';
import '../../features/dashboard/caregiver_dashboard.dart';
import '../../features/dashboard/link_blind_user_screen.dart';
import '../../features/tracking/live_tracking_screen.dart';
import '../../features/alerts/alerts_screen.dart';
import '../../features/history/history_screen.dart';
import '../../features/settings/settings_screen.dart';

/// NOTE: BlindDashboard is REMOVED.
/// The blind user operates the physical SmartCane hardware (ESP32) only.
/// This app is exclusively for Caregivers.
///
/// IMPORTANT: routes that need the blind user's id (caregiverDashboard,
/// liveTracking, alerts, history) must be pushed with:
///
///   Navigator.pushNamed(context, AppRouter.caregiverDashboard, arguments: blindUserId);
///
/// where blindUserId is a String (the blind user's UUID), not the caregiver's
/// own auth id.
class AppRouter {
  static const String splash             = '/';
  static const String login              = '/login';
  static const String caregiverDashboard = '/caregiver-dashboard';
  static const String blindUserWelcome   = '/blind-user-welcome';
  static const String linkBlindUser       = '/link-blind-user';
  static const String liveTracking       = '/live-tracking';
  static const String alerts             = '/alerts';
  static const String history            = '/history';
  static const String settings           = '/settings';

  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppRouter.splash:
        return _fadeRoute(const SplashScreen());

      case AppRouter.login:
        return _fadeRoute(const LoginScreen());

      case AppRouter.caregiverDashboard:
        final userId = _requireUserId(settings);
        return _slideRoute(CaregiverDashboard(userId: userId));

      case AppRouter.linkBlindUser:
        return _slideRoute(const LinkBlindUserScreen());

      case AppRouter.blindUserWelcome:
        return _slideRoute(const BlindUserWelcomeScreen());

      case AppRouter.liveTracking:
        final userId = _requireUserId(settings);
        return _slideRoute(LiveTrackingScreen(userId: userId));

      case AppRouter.alerts:
        final userId = _requireUserId(settings);
        return _slideRoute(AlertsScreen(userId: userId));

      case AppRouter.history:
        final userId = _requireUserId(settings);
        return _slideRoute(HistoryScreen(userId: userId));

      case AppRouter.settings:
        return _slideRoute(const SettingsScreen());

      default:
        return _fadeRoute(const SplashScreen());
    }
  }

  /// Extracts the blind user's id passed as route arguments.
  /// If it's missing or the wrong type, falls back to an error screen
  /// instead of crashing with a cryptic cast exception.
  static String _requireUserId(RouteSettings settings) {
    final args = settings.arguments;
    if (args is String && args.isNotEmpty) {
      return args;
    }
    throw FlutterError(
      'AppRouter: route "${settings.name}" requires a String userId argument.\n'
      'Use: Navigator.pushNamed(context, "${settings.name}", arguments: blindUserId);',
    );
  }

  static PageRoute _fadeRoute(Widget page) => PageRouteBuilder(
        pageBuilder: (_, __, ___) => page,
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
        transitionDuration: const Duration(milliseconds: 400),
      );

  static PageRoute _slideRoute(Widget page) => PageRouteBuilder(
        pageBuilder: (_, __, ___) => page,
        transitionsBuilder: (_, animation, __, child) => SlideTransition(
          position: Tween(begin: const Offset(1.0, 0.0), end: Offset.zero)
              .chain(CurveTween(curve: Curves.easeOutCubic))
              .animate(animation),
          child: child,
        ),
        transitionDuration: const Duration(milliseconds: 350),
      );
}