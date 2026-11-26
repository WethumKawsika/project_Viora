import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/router/app_router.dart';
import '../../core/services/supabase_service.dart';
import '../../core/services/fcm_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fadeAnim;
  late Animation<double> _scaleAnim;
  late Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1800));

    _fadeAnim = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _ctrl, curve: const Interval(0, 0.5)));

    _scaleAnim = Tween<double>(begin: 0.7, end: 1).animate(
        CurvedAnimation(
            parent: _ctrl,
            curve: const Interval(0, 0.6, curve: Curves.elasticOut)));

    _pulseAnim = Tween<double>(begin: 1, end: 1.05).animate(
        CurvedAnimation(
            parent: _ctrl,
            curve: const Interval(0.6, 1, curve: Curves.easeInOut)));

    _ctrl.forward();
    _navigate();
  }

  void _navigate() async {
    await Future.delayed(const Duration(milliseconds: 2600));
    if (!mounted) return;
    // App is caregiver-only. Blind user uses hardware, not the app.
    final user = SupabaseService.currentUser;
    
    if (user != null) {
     print('Calling registerFcmToken for user ${user.id}');
await FcmService.registerFcmToken(user.id); // Fetch the linked blind user ID
      final blindUserId = await SupabaseService.getLinkedBlindUserId(user.id);
      if (!mounted) return;
      
      if (blindUserId != null) {
        Navigator.pushReplacementNamed(
          context,
          AppRouter.caregiverDashboard,
          arguments: blindUserId,
        );
      } else {
        // Caregiver has no linked blind user, show login to re-authenticate
        Navigator.pushReplacementNamed(context, AppRouter.login);
      }
    } else {
      // No user logged in, show login screen
      Navigator.pushReplacementNamed(context, AppRouter.login);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Container(
        decoration: const BoxDecoration(gradient: AppTheme.bgGradient),
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, __) => FadeTransition(
            opacity: _fadeAnim,
            child: ScaleTransition(
              scale: _scaleAnim,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Pulsing logo
                    ScaleTransition(
                      scale: _pulseAnim,
                      child: Container(
                        width: 120, height: 120,
                        decoration: BoxDecoration(
                          gradient: AppTheme.primaryGradient,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.primary.withOpacity(0.45),
                              blurRadius: 44,
                              spreadRadius: 10,
                            ),
                          ],
                        ),
                        child: const Icon(Icons.accessibility_new_rounded,
                            color: Colors.white, size: 60),
                      ),
                    ),
                    const SizedBox(height: 28),
                    ShaderMask(
                      shaderCallback: (b) =>
                          AppTheme.primaryGradient.createShader(b),
                      child: const Text('SmartCane',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 38,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -1,
                          )),
                    ),
                    const SizedBox(height: 8),
                    const Text('Caregiver Monitoring App',
                        style: TextStyle(
                            color: AppTheme.textSecondary, fontSize: 14)),
                    const SizedBox(height: 6),
                    const Text('Blind user operates the physical device',
                        style: TextStyle(
                            color: AppTheme.textMuted, fontSize: 12)),
                    const SizedBox(height: 56),
                    // Loading indicator
                    SizedBox(
                      width: 32, height: 32,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppTheme.primary.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
