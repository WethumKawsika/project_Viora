// lib/core/services/notification_service.dart
//
// FirebaseMessaging on its own only shows a system-tray notification
// when the app is backgrounded/terminated - in the FOREGROUND it
// delivers the message silently to onMessage with nothing shown on
// screen. This service:
//   1. Builds an attractive local notification for the foreground case
//      (BigTextStyle, brand color, high priority/heads-up).
//   2. Handles taps in ALL three app states (foreground local
//      notification tap, background system notification tap, and
//      terminated -> app launched by tapping the notification) and
//      routes every one of them to the same AlertDetailScreen.
//
// Uses a global navigatorKey since a notification tap can happen with
// no BuildContext of our own handy (e.g. app was fully closed).

import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'supabase_service.dart';
import '../../features/alerts/alert_detail_screen.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

class NotificationService {
  static final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static const _channel = AndroidNotificationChannel(
    'smartcane_alerts',
    'SmartCane Alerts',
    description: 'Fall, SOS and obstacle alerts from the cane',
    importance: Importance.max,
  );

  static Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);

    await _local.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (response) {
        final alertId = response.payload;
        if (alertId != null && alertId.isNotEmpty) {
          _openAlertById(alertId);
        }
      },
    );

    await _local
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_channel);

    await _local
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();

    // 1) App is OPEN right now -> build our own rich notification.
    FirebaseMessaging.onMessage.listen(_showForegroundNotification);

    // 2) App was in the BACKGROUND, user tapped the system notification.
    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      final alertId = message.data['alert_id'];
      if (alertId != null) _openAlertById(alertId);
    });

    // 3) App was fully CLOSED and got launched by tapping the notification.
    final initialMessage =
        await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      final alertId = initialMessage.data['alert_id'];
      if (alertId != null) _openAlertById(alertId);
    }
  }

  static Future<void> _showForegroundNotification(RemoteMessage message) async {
    final data = message.data;
    final title = message.notification?.title ?? data['title'] ?? 'SmartCane Alert';
    final body = data['message'] ?? message.notification?.body ?? '';

    final androidDetails = AndroidNotificationDetails(
      _channel.id,
      _channel.name,
      channelDescription: _channel.description,
      importance: Importance.max,
      priority: Priority.high,
      color: const Color(0xFFEF4444),
      icon: '@mipmap/ic_launcher',
      styleInformation: BigTextStyleInformation(
        '$body\n\n📍 Tap to see the live location and full details.',
        contentTitle: title,
      ),
      category: AndroidNotificationCategory.alarm,
      fullScreenIntent: data['type'] == 'fall',
    );

    await _local.show(
      message.hashCode,
      title,
      body,
      NotificationDetails(android: androidDetails),
      payload: data['alert_id'],
    );
  }

  static Future<void> _openAlertById(String alertId) async {
    // Poll briefly for a navigator - a cold-start tap can fire this
    // before MaterialApp has finished its first build.
    for (var i = 0; i < 20 && rootNavigatorKey.currentState == null; i++) {
      await Future.delayed(const Duration(milliseconds: 100));
    }

    final navigator = rootNavigatorKey.currentState;
    if (navigator == null) return;

    try {
      final alert = await SupabaseService.getAlertById(alertId);
      if (alert == null) return;
      navigator.push(
        MaterialPageRoute(builder: (_) => AlertDetailScreen(alert: alert)),
      );
    } catch (_) {
      // If the fetch fails (offline, RLS, etc.) we just don't navigate -
      // better than crashing on a notification tap.
    }
  }
}
