import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/router/app_router.dart';
import '../../core/services/supabase_service.dart';
import '../../core/services/fcm_service.dart';

/// Only Caregivers use the phone app.
/// Blind user operates the physical SmartCane hardware only.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _emailCtrl = TextEditingController();
  final _passCtrl  = TextEditingController();
  bool _loading    = false;
  bool _obscure    = true;
  String? _error;
  late AnimationController _animCtrl;

  // 'caregiver' | 'blind_user' — chosen with the toggle below the logo.
  String _role = 'caregiver';

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800))
      ..forward();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_emailCtrl.text.trim().isEmpty || _passCtrl.text.isEmpty) {
      setState(() => _error = 'Please enter your email and password');
      return;
    }
    setState(() { _loading = true; _error = null; });

    try {
      await SupabaseService.signIn(_emailCtrl.text.trim(), _passCtrl.text);
      final user = SupabaseService.currentUser;

      if (user == null) {
        setState(() => _error = 'Login failed. Please try again.');
        return;
      }

      print('Calling registerFcmToken for user ${user.id}');
await FcmService.registerFcmToken(user.id);

      // Keep the profile's role in sync with what the person selected on
      // this screen, so `link_blind_user_by_email` (server-side) can find
      // them correctly later.
      await SupabaseService.setMyRole(_role);

      if (!mounted) return;

      if (_role == 'blind_user') {
        Navigator.pushReplacementNamed(context, AppRouter.blindUserWelcome);
        return;
      }

      final blindUserId = await SupabaseService.getLinkedBlindUserId(user.id);
      if (!mounted) return;

      Navigator.pushReplacementNamed(
        context,
        AppRouter.caregiverDashboard,
        arguments: blindUserId, // may be null — dashboard handles that
      );
    } catch (e) {
      // ignore: avoid_print
      print('LOGIN ERROR: $e'); // check debug console for the real cause
      setState(() => _error = 'Invalid email or password. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Container(
        decoration: const BoxDecoration(gradient: AppTheme.bgGradient),
        child: SafeArea(
          child: FadeTransition(
            opacity: _animCtrl,
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 56),

                  // ── Logo ────────────────────────────────────────────
                  Center(
                    child: Column(
                      children: [
                        Container(
                          width: 100, height: 100,
                          decoration: BoxDecoration(
                            gradient: AppTheme.primaryGradient,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.primary.withOpacity(0.45),
                                blurRadius: 36, spreadRadius: 6,
                              ),
                            ],
                          ),
                          child: const Icon(Icons.accessibility_new_rounded,
                              color: Colors.white, size: 52),
                        ),
                        const SizedBox(height: 20),
                        ShaderMask(
                          shaderCallback: (b) =>
                              AppTheme.primaryGradient.createShader(b),
                          child: const Text('SmartCane',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 36,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -1,
                              )),
                        ),
                        const SizedBox(height: 6),
                        const Text('Caregiver Monitoring App',
                            style: TextStyle(
                                color: AppTheme.textSecondary, fontSize: 14)),
                        const SizedBox(height: 12),

                        // Role toggle: Caregiver / Blind User
                        _RoleToggle(
                          role: _role,
                          onChanged: (r) => setState(() => _role = r),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 48),

                  // ── Info box: how it works ───────────────────────────
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceElevated,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('How it works',
                            style: TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            )),
                        const SizedBox(height: 12),
                        _infoRow(
                          icon: Icons.accessibility_new_rounded,
                          color: AppTheme.secondary,
                          title: 'Blind User',
                          subtitle: 'Uses the SmartCane hardware only\n'
                              '(buttons, vibration, voice — NO phone needed)',
                        ),
                        const SizedBox(height: 10),
                        _infoRow(
                          icon: Icons.phone_android_rounded,
                          color: AppTheme.primary,
                          title: 'Caregiver',
                          subtitle: 'Uses this app to monitor live location,\n'
                              'receive SOS alerts & track daily activity',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),

                  // ── Form ────────────────────────────────────────────
                  Text(
                    _role == 'caregiver' ? 'Caregiver Sign In' : 'Blind User Sign In',
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _role == 'caregiver'
                        ? 'Enter your credentials to continue'
                        : 'First time here? Just log in once — your caregiver '
                          'can then add you using this email.',
                    style: const TextStyle(
                        color: AppTheme.textSecondary, fontSize: 14),
                  ),
                  const SizedBox(height: 24),

                  // Email
                  _label('Email Address'),
                  const SizedBox(height: 8),
                  _textField(
                    ctrl: _emailCtrl,
                    hint: _role == 'caregiver'
                        ? 'caregiver@example.com'
                        : 'blinduser@example.com',
                    icon: Icons.email_outlined,
                    keyboard: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 16),

                  // Password
                  _label('Password'),
                  const SizedBox(height: 8),
                  _textField(
                    ctrl: _passCtrl,
                    hint: '••••••••',
                    icon: Icons.lock_outline_rounded,
                    obscure: _obscure,
                    suffix: IconButton(
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: AppTheme.textMuted, size: 20,
                      ),
                      onPressed: () =>
                          setState(() => _obscure = !_obscure),
                    ),
                  ),

                  // Error
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppTheme.danger.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: AppTheme.danger.withOpacity(0.4)),
                      ),
                      child: Row(children: [
                        const Icon(Icons.error_outline,
                            color: AppTheme.danger, size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(_error!,
                              style: const TextStyle(
                                  color: AppTheme.danger, fontSize: 13)),
                        ),
                      ]),
                    ),
                  ],
                  const SizedBox(height: 28),

                  // Sign In button
                  GestureDetector(
                    onTap: _loading ? null : _login,
                    child: Container(
                      width: double.infinity, height: 58,
                      decoration: BoxDecoration(
                        gradient: AppTheme.primaryGradient,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.primary.withOpacity(0.4),
                            blurRadius: 22,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Center(
                        child: _loading
                            ? const SizedBox(
                                width: 22, height: 22,
                                child: CircularProgressIndicator(
                                    color: Colors.white, strokeWidth: 2))
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.login_rounded,
                                      color: Colors.white, size: 20),
                                  const SizedBox(width: 8),
                                  Text(
                                    _role == 'caregiver'
                                        ? 'Sign In as Caregiver'
                                        : 'Sign In as Blind User',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _infoRow({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 38, height: 38,
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: TextStyle(
                      color: color,
                      fontSize: 13,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(subtitle,
                  style: const TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 12,
                      height: 1.4)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _label(String t) => Text(t,
      style: const TextStyle(
          color: AppTheme.textSecondary,
          fontSize: 13,
          fontWeight: FontWeight.w600));

  Widget _textField({
    required TextEditingController ctrl,
    required String hint,
    required IconData icon,
    TextInputType? keyboard,
    bool obscure = false,
    Widget? suffix,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
      ),
      child: TextField(
        controller: ctrl,
        keyboardType: keyboard,
        obscureText: obscure,
        style: const TextStyle(color: AppTheme.textPrimary, fontSize: 15),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle:
              const TextStyle(color: AppTheme.textMuted, fontSize: 15),
          prefixIcon:
              Icon(icon, color: AppTheme.primary, size: 20),
          suffixIcon: suffix,
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
      ),
    );
  }
}

// ─── Role Toggle (Caregiver / Blind User) ─────────────────────────────────
class _RoleToggle extends StatelessWidget {
  final String role; // 'caregiver' | 'blind_user'
  final ValueChanged<String> onChanged;

  const _RoleToggle({required this.role, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _option(
            label: 'Caregiver',
            icon: Icons.phone_android_rounded,
            value: 'caregiver',
          ),
          _option(
            label: 'Blind User',
            icon: Icons.accessibility_new_rounded,
            value: 'blind_user',
          ),
        ],
      ),
    );
  }

  Widget _option({
    required String label,
    required IconData icon,
    required String value,
  }) {
    final selected = role == value;
    return GestureDetector(
      onTap: () => onChanged(value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primary.withOpacity(0.15) : null,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? AppTheme.primary.withOpacity(0.6)
                : Colors.transparent,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                color: selected ? AppTheme.primary : AppTheme.textMuted,
                size: 15),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: selected ? AppTheme.primary : AppTheme.textMuted,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}