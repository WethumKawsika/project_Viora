import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FcmService {
  static Future<void> registerFcmToken(String userId) async {
    try {
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission();
      print('FCM permission: $settings');

      final token = await messaging.getToken();
      print('FCM token: $token');

      if (token == null) {
        print('FCM token is null');
      }

      if (token != null) {
        await Supabase.instance.client.from('caregiver_tokens').upsert(
          {
            'user_id': userId,
            'fcm_token': token,
          },
          onConflict: 'user_id',
        );
      }
    } catch (error, stackTrace) {
      print('FCM registration failed: $error');
      print(stackTrace);
    }
  }
}