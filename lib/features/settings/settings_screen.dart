import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common_widgets.dart';
import '../../core/services/supabase_service.dart';
import '../../core/router/app_router.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _sosNotif = true;
  bool _fallNotif = true;
  bool _batteryNotif = true;
  bool _aiNotif = false;
  bool _vibration = true;
  bool _autoSOS = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Container(
        decoration: const BoxDecoration(gradient: AppTheme.bgGradient),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Settings',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 24),

                // Profile Card
                _ProfileCard(),
                const SizedBox(height: 20),

                // Linked Blind User
                const _LinkedBlindUserSection(),
                const SizedBox(height: 16),

                // Device Settings
                _SettingsSection(
                  title: '📡 Device',
                  children: [
                    _SettingsTile(
                      icon: Icons.bluetooth_rounded,
                      label: 'Bluetooth',
                      subtitle: 'Connect to SmartCane',
                      trailing: const Icon(Icons.chevron_right_rounded,
                          color: AppTheme.textMuted),
                    ),
                    _SettingsTile(
                      icon: Icons.wifi_rounded,
                      label: 'Device ID',
                      subtitle: 'ESP32-SC-001',
                      trailing: const Icon(Icons.chevron_right_rounded,
                          color: AppTheme.textMuted),
                    ),
                    _SettingsTile(
                      icon: Icons.system_update_rounded,
                      label: 'Firmware Update',
                      subtitle: 'v2.1.4 (Latest)',
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.accent.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'Up to date',
                          style: TextStyle(
                            color: AppTheme.accent,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Notifications
                _SettingsSection(
                  title: '🔔 Notifications',
                  children: [
                    _SwitchTile(
                      icon: Icons.sos_rounded,
                      label: 'SOS Alerts',
                      subtitle: 'Emergency button alerts',
                      color: AppTheme.danger,
                      value: _sosNotif,
                      onChanged: (v) => setState(() => _sosNotif = v),
                    ),
                    _SwitchTile(
                      icon: Icons.person_off_rounded,
                      label: 'Fall Detection',
                      subtitle: 'Fall event notifications',
                      color: AppTheme.warning,
                      value: _fallNotif,
                      onChanged: (v) => setState(() => _fallNotif = v),
                    ),
                    _SwitchTile(
                      icon: Icons.battery_alert_rounded,
                      label: 'Low Battery',
                      subtitle: 'Alert when below 20%',
                      color: AppTheme.accent,
                      value: _batteryNotif,
                      onChanged: (v) => setState(() => _batteryNotif = v),
                    ),
                    _SwitchTile(
                      icon: Icons.visibility_rounded,
                      label: 'AI Object Detection',
                      subtitle: 'Object detection alerts',
                      color: AppTheme.secondary,
                      value: _aiNotif,
                      onChanged: (v) => setState(() => _aiNotif = v),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Cane Settings
                _SettingsSection(
                  title: '🦯 Cane Behaviour',
                  children: [
                    _SwitchTile(
                      icon: Icons.vibration_rounded,
                      label: 'Vibration Alerts',
                      subtitle: 'Vibrate on obstacle detection',
                      color: AppTheme.primary,
                      value: _vibration,
                      onChanged: (v) => setState(() => _vibration = v),
                    ),
                    _SwitchTile(
                      icon: Icons.sos_rounded,
                      label: 'Auto SOS on Fall',
                      subtitle: 'Send SOS 10s after fall',
                      color: AppTheme.danger,
                      value: _autoSOS,
                      onChanged: (v) => setState(() => _autoSOS = v),
                    ),
                    _SettingsTile(
                      icon: Icons.straighten_rounded,
                      label: 'Obstacle Distance',
                      subtitle: '50 cm threshold',
                      trailing: const Icon(Icons.chevron_right_rounded,
                          color: AppTheme.textMuted),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Emergency Contacts
                _SettingsSection(
                  title: '📞 Emergency Contacts',
                  children: [
                    _ContactTile(name: 'Amara Silva', phone: '+94 77 123 4567', relation: 'Son'),
                    _ContactTile(name: 'Nimal Perera', phone: '+94 71 987 6543', relation: 'Doctor'),
                    _SettingsTile(
                      icon: Icons.add_circle_outline_rounded,
                      label: 'Add Contact',
                      subtitle: 'Add emergency contact',
                      trailing: const Icon(Icons.chevron_right_rounded,
                          color: AppTheme.textMuted),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // About
                _SettingsSection(
                  title: 'ℹ️ About',
                  children: [
                    _SettingsTile(
                      icon: Icons.info_outline_rounded,
                      label: 'App Version',
                      subtitle: 'v1.0.0 — SmartCane',
                    ),
                    _SettingsTile(
                      icon: Icons.privacy_tip_outlined,
                      label: 'Privacy Policy',
                      trailing: const Icon(Icons.chevron_right_rounded,
                          color: AppTheme.textMuted),
                    ),
                    _SettingsTile(
                      icon: Icons.help_outline_rounded,
                      label: 'Help & Support',
                      trailing: const Icon(Icons.chevron_right_rounded,
                          color: AppTheme.textMuted),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Sign Out
                GestureDetector(
                  onTap: () async {
                    await SupabaseService.signOut();
                    if (context.mounted) {
                      Navigator.pushReplacementNamed(context, AppRouter.login);
                    }
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      color: AppTheme.danger.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: AppTheme.danger.withOpacity(0.4)),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.logout_rounded,
                            color: AppTheme.danger, size: 18),
                        SizedBox(width: 8),
                        Text(
                          'Sign Out',
                          style: TextStyle(
                            color: AppTheme.danger,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 80),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Profile Card ─────────────────────────────────────────────────────────
class _ProfileCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GlowCard(
      gradient: LinearGradient(
        colors: [
          AppTheme.primary.withOpacity(0.15),
          AppTheme.secondary.withOpacity(0.1),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              gradient: AppTheme.primaryGradient,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.person_rounded,
                color: Colors.white, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Ahmed Silva',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Text(
                  'Caregiver Account',
                  style: TextStyle(
                      color: AppTheme.textSecondary, fontSize: 13),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppTheme.accent.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        '● Active',
                        style: TextStyle(
                          color: AppTheme.accent,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.edit_rounded,
              color: AppTheme.textMuted, size: 20),
        ],
      ),
    );
  }
}

// ─── Linked Blind User ────────────────────────────────────────────────────
class _LinkedBlindUserSection extends StatefulWidget {
  const _LinkedBlindUserSection();

  @override
  State<_LinkedBlindUserSection> createState() => _LinkedBlindUserSectionState();
}

class _LinkedBlindUserSectionState extends State<_LinkedBlindUserSection> {
  Map<String, dynamic>? _linked;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    setState(() => _loading = true);
    final info = await SupabaseService.getLinkedBlindUserInfo();
    if (!mounted) return;
    setState(() {
      _linked = info;
      _loading = false;
    });
  }

  Future<void> _showLinkDialog() async {
    final ctrl = TextEditingController();
    bool submitting = false;
    String? error;

    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.surfaceElevated,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            _linked == null ? 'Link Blind User' : 'Link a Different Blind User',
            style: const TextStyle(color: AppTheme.textPrimary, fontSize: 17),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enter the email the blind user signed up with. '
                'Their account is linked automatically once it matches.',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: ctrl,
                autofocus: true,
                keyboardType: TextInputType.emailAddress,
                style: const TextStyle(color: AppTheme.textPrimary),
                decoration: InputDecoration(
                  hintText: 'blinduser@example.com',
                  hintStyle: const TextStyle(color: AppTheme.textMuted),
                  prefixIcon: const Icon(Icons.email_outlined, color: AppTheme.primary, size: 20),
                  filled: true,
                  fillColor: AppTheme.background,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              if (error != null) ...[
                const SizedBox(height: 10),
                Text(error!, style: const TextStyle(color: AppTheme.danger, fontSize: 12)),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: submitting ? null : () => Navigator.pop(dialogContext),
              child: const Text('Cancel', style: TextStyle(color: AppTheme.textMuted)),
            ),
            TextButton(
              onPressed: submitting
                  ? null
                  : () async {
                      final email = ctrl.text.trim();
                      if (email.isEmpty || !email.contains('@')) {
                        setDialogState(() => error = 'Enter a valid email address');
                        return;
                      }
                      setDialogState(() {
                        submitting = true;
                        error = null;
                      });
                      try {
                        final result = await SupabaseService.linkBlindUserByEmail(email);
                        if (dialogContext.mounted) Navigator.pop(dialogContext);
                        await _refresh();
                        if (mounted) {
                          final name = (result['full_name'] as String?)?.trim();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Linked to ${name?.isNotEmpty == true ? name : 'blind user'} successfully',
                              ),
                              backgroundColor: AppTheme.accent,
                            ),
                          );
                        }
                      } catch (e) {
                        setDialogState(() {
                          submitting = false;
                          error = e.toString().replaceFirst('Exception: ', '');
                        });
                      }
                    },
              child: submitting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primary),
                    )
                  : const Text('Link', style: TextStyle(color: AppTheme.primary, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '🦯 Linked Blind User',
          style: TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: AppTheme.surfaceElevated,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.border),
          ),
          child: _loading
              ? const Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primary),
                    ),
                  ),
                )
              : _linked == null
                  ? GestureDetector(
                      onTap: _showLinkDialog,
                      child: _SettingsTile(
                        icon: Icons.person_add_alt_1_rounded,
                        label: 'Link Blind User',
                        subtitle: 'Add by email — none linked yet',
                        trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                      ),
                    )
                  : Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              gradient: AppTheme.primaryGradient,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.accessibility_new_rounded, color: Colors.white, size: 22),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  (_linked!['full_name'] as String?)?.isNotEmpty == true
                                      ? _linked!['full_name']
                                      : 'Blind User',
                                  style: const TextStyle(
                                    color: AppTheme.textPrimary,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  _linked!['device_id'] != null
                                      ? 'Device: ${_linked!['device_id']}'
                                      : 'No device paired yet',
                                  style: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          GestureDetector(
                            onTap: _showLinkDialog,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: AppTheme.primary.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'Change',
                                style: TextStyle(
                                  color: AppTheme.primary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
        ),
      ],
    );
  }
}

// ─── Settings Section ─────────────────────────────────────────────────────
class _SettingsSection extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _SettingsSection({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: AppTheme.surfaceElevated,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.border),
          ),
          child: Column(
            children: children
                .asMap()
                .entries
                .map((entry) {
                  final isLast = entry.key == children.length - 1;
                  return Column(
                    children: [
                      entry.value,
                      if (!isLast)
                        const Divider(
                          height: 1,
                          color: AppTheme.border,
                          indent: 56,
                        ),
                    ],
                  );
                })
                .toList(),
          ),
        ),
      ],
    );
  }
}

// ─── Settings Tile ────────────────────────────────────────────────────────
class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? subtitle;
  final Widget? trailing;

  const _SettingsTile({
    required this.icon,
    required this.label,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppTheme.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppTheme.primary, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: const TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

// ─── Switch Tile ──────────────────────────────────────────────────────────
class _SwitchTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final Color color;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SwitchTile({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.color,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeColor: color,
          ),
        ],
      ),
    );
  }
}

// ─── Contact Tile ─────────────────────────────────────────────────────────
class _ContactTile extends StatelessWidget {
  final String name;
  final String phone;
  final String relation;

  const _ContactTile({
    required this.name,
    required this.phone,
    required this.relation,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              gradient: AppTheme.primaryGradient,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                name[0],
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '$relation · $phone',
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.call_rounded, color: AppTheme.accent, size: 20),
        ],
      ),
    );
  }
}