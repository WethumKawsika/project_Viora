// lib/features/alerts/alert_detail_screen.dart
//
// Shown when a caregiver taps an alert card in AlertsScreen, OR taps a
// push notification (from NotificationService, foreground/background/
// terminated - see core/services/notification_service.dart).
//
// Design goal: a fall alert is urgent - this screen should read clearly
// at a glance (big severity-colored header, the blind user's id front
// and center, one unmissable button to open the live location).

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_theme.dart';
import '../../core/models/alert_model.dart';
import '../../core/services/supabase_service.dart';

class AlertDetailScreen extends StatefulWidget {
  const AlertDetailScreen({super.key, required this.alert});

  final AlertModel alert;

  @override
  State<AlertDetailScreen> createState() => _AlertDetailScreenState();
}

class _AlertDetailScreenState extends State<AlertDetailScreen> {
  late AlertModel _alert;

  @override
  void initState() {
    super.initState();
    _alert = widget.alert;
    if (!_alert.isRead) {
      SupabaseService.markAlertRead(_alert.id);
    }
  }

  Color get _severityColor {
    switch (_alert.severity) {
      case 'critical':
        return AppTheme.danger;
      case 'warning':
        return AppTheme.warning;
      default:
        return AppTheme.primary;
    }
  }

  IconData get _icon {
    switch (_alert.type) {
      case 'sos':
        return Icons.sos_rounded;
      case 'fall':
        return Icons.person_off_rounded;
      case 'battery':
        return Icons.battery_alert_rounded;
      case 'object':
        return Icons.visibility_rounded;
      case 'obstacle':
        return Icons.warning_rounded;
      default:
        return Icons.notifications_rounded;
    }
  }

  String _formatFull(DateTime dt) {
    final local = dt.toLocal();
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final h = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final ampm = local.hour >= 12 ? 'PM' : 'AM';
    final min = local.minute.toString().padLeft(2, '0');
    return '${local.day} ${months[local.month - 1]} ${local.year}, $h:$min $ampm';
  }

  Future<void> _openMaps() async {
    final url = _alert.mapsUrl;
    if (url == null) return;
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open Google Maps')),
      );
    }
  }

  void _copyUserId() {
    Clipboard.setData(ClipboardData(text: _alert.userId));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Blind user ID copied'),
        backgroundColor: AppTheme.surfaceElevated,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppTheme.surfaceElevated,
            title: const Text('Delete this alert?',
                style: TextStyle(color: AppTheme.textPrimary)),
            content: const Text(
              'This will permanently remove the alert from your history.',
              style: TextStyle(color: AppTheme.textSecondary),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Cancel')),
              TextButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Delete',
                      style: TextStyle(color: AppTheme.danger))),
            ],
          ),
        ) ??
        false;

    if (confirmed && mounted) {
      await SupabaseService.deleteAlert(_alert.id);
      if (mounted) Navigator.of(context).pop(true); // true = "was deleted"
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Container(
        decoration: const BoxDecoration(gradient: AppTheme.bgGradient),
        child: SafeArea(
          child: Column(
            children: [
              // Top bar
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_rounded,
                          color: AppTheme.textPrimary),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded,
                          color: AppTheme.danger),
                      onPressed: _confirmDelete,
                    ),
                  ],
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Severity-colored hero icon
                      Center(
                        child: Container(
                          width: 96,
                          height: 96,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [
                                _severityColor.withOpacity(0.25),
                                _severityColor.withOpacity(0.06),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            border: Border.all(
                                color: _severityColor.withOpacity(0.4),
                                width: 1.5),
                          ),
                          child: Icon(_icon, color: _severityColor, size: 44),
                        ),
                      ),
                      const SizedBox(height: 20),

                      Text(
                        _alert.title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: _severityColor.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _alert.severity.toUpperCase(),
                            style: TextStyle(
                              color: _severityColor,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Message card
                      _InfoCard(
                        icon: Icons.chat_bubble_outline_rounded,
                        label: 'Message',
                        color: _severityColor,
                        child: Text(
                          _alert.message,
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 14,
                            height: 1.4,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Timestamp card
                      _InfoCard(
                        icon: Icons.access_time_rounded,
                        label: 'Reported at',
                        color: AppTheme.primary,
                        child: Text(
                          _formatFull(_alert.createdAt),
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Blind user ID card, with copy button
                      _InfoCard(
                        icon: Icons.badge_outlined,
                        label: 'Blind User ID',
                        color: AppTheme.accent,
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                _alert.userId,
                                style: const TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontSize: 13,
                                  fontFamily: 'monospace',
                                  fontWeight: FontWeight.w600,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.copy_rounded,
                                  color: AppTheme.textMuted, size: 18),
                              onPressed: _copyUserId,
                              tooltip: 'Copy ID',
                            ),
                          ],
                        ),
                      ),

                      if (_alert.mapsUrl != null) ...[
                        const SizedBox(height: 14),
                        _InfoCard(
                          icon: Icons.location_on_rounded,
                          label: 'Location at time of alert',
                          color: AppTheme.danger,
                          child: Text(
                            '${_alert.latitude!.toStringAsFixed(5)}, '
                            '${_alert.longitude!.toStringAsFixed(5)}',
                            style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 13,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // The big, unmissable "go there" button
                        SizedBox(
                          width: double.infinity,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF2563EB), Color(0xFF7C3AED)],
                              ),
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF2563EB)
                                      .withOpacity(0.35),
                                  blurRadius: 20,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: _openMaps,
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 18),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.map_rounded,
                                          color: Colors.white, size: 22),
                                      SizedBox(width: 10),
                                      Text(
                                        'Open Live Location in Google Maps',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Widget child;

  const _InfoCard({
    required this.icon,
    required this.label,
    required this.color,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}
