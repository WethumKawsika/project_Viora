import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/theme/app_theme.dart';
import 'core/router/app_router.dart';
import 'firebase_options.dart';

// Top-level function - background/terminated state වලදී data message එකක් ආවොත් මේක call වෙනවා.
// (notification-type messages Android/iOS OS එකෙන්ම automatic show වෙනවා, මේක ඕන වෙන්නේ
// data-only messages handle කරන්න හෝ background වලදී custom logic run කරන්න නම් විතරයි)
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Background handler එකක් run වෙන්නේ separate isolate එකක නිසා,
  // මේකට ඕන දෙයක් නම් මෙතන Firebase.initializeApp() එකත් නැවත call කරන්න ඕන.
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  print('Handling a background message: ${message.messageId}');
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase initialize කරන්න ඕන - FCM token generate වෙන්න, notification receive වෙන්න ඕනම කලින්
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await FirebaseMessaging.instance.setAutoInitEnabled(true);
  final initialToken = await FirebaseMessaging.instance.getToken();
  print('Firebase initialized. initial FCM token (main): $initialToken');

  // Background message handler එක register කරන්න (app killed/background වලදී)
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  await Supabase.initialize(
    url: 'https://vlijeasdqukawmexyfyk.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InZsaWplYXNkcXVrYXdtZXh5ZnlrIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODUwNDM5ODIsImV4cCI6MjEwMDYxOTk4Mn0.1nz3PskcT0qRLpqvlPh0l7ychg18XL_a9Urzc0zjEkI',
  );

  runApp(const SmartCaneApp());
}

class SmartCaneApp extends StatelessWidget {
  const SmartCaneApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SmartCane',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      initialRoute: AppRouter.splash,
      onGenerateRoute: AppRouter.generateRoute,
    );
  }
}