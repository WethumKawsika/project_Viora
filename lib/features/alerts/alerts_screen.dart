import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/supabase_service.dart';
import '../../core/services/alerts_poller.dart';
import '../../core/models/alert_model.dart';
import 'alert_detail_screen.dart';

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key, required this.userId});

  final String userId;

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen>
    with SingleTickerProviderStateMixin {
  late final String _userId;
  late TabController _tabCtrl;
  late AlertsPoller _poller;
  String _filter = 'all';
  List<AlertModel> _alerts = [];
  bool _loading = true;

  final List<Map<String, String>> _tabs = [
    {'key': 'all', 'label': 'All'},
    {'key': 'sos', 'label': 'SOS'},
    {'key': 'fall', 'label': 'Fall'},
    {'key': 'battery', 'label': 'Battery'},
    {'key': 'object', 'label': 'AI'},
  ];

  @override
  void initState() {
    super.initState();
    _userId = widget.userId;
    _tabCtrl = TabController(length: _tabs.length, vsync: this);
    _tabCtrl.addListener(() {
      setState(() => _filter = _tabs[_tabCtrl.index]['key']!);
    });

    _poller = AlertsPoller(_userId);
    _poller.startPolling((alerts) {
      if (!mounted) return;
      setState(() {
        _alerts = alerts;
        _loading = false;
      });
    });
  }

  @override
  void dispose() {
    _poller.stopPolling();
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Container(
        decoration: const BoxDecoration(gradient: AppTheme.bgGradient),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    const Text(
                      'Alerts',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Spacer(),
                    // Mark all read
                    GestureDetector(
                      onTap: () async {
                        await SupabaseService.markAllAlertsRead(_userId);
                      },
                      child: const Text(
                        'Mark all read',
                        style: TextStyle(
                          color: AppTheme.primary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Filter Tabs
              Container(
                height: 40,
                margin: const EdgeInsets.only(bottom: 4),
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: _tabs.length,
                  itemBuilder: (_, i) {
                    final isSelected = _filter == _tabs[i]['key'];
                    return GestureDetector(
                      onTap: () {
                        _tabCtrl.animateTo(i);
                        setState(() => _filter = _tabs[i]['key']!);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppTheme.primary
                              : AppTheme.surfaceElevated,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isSelected
                                ? AppTheme.primary
                                : AppTheme.border,
                          ),
                        ),
                        child: Text(
                          _tabs[i]['label']!,
                          style: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : AppTheme.textSecondary,
                            fontSize: 13,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),

              // Alerts List
              Expanded(
                child: _loading
                    ? const Center(
                        child: CircularProgressIndicator(color: AppTheme.primary),
                      )
                    : _buildAlertsList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAlertsList() {
    // Real alerts only - no demo/fake fallback. An empty list here means
    // there are genuinely no alerts yet (or the 'alerts' table's RLS
    // policy is blocking the caregiver from reading rows for this user).
    final allAlerts = _alerts;
    final filtered = _filter == 'all'
        ? allAlerts
        : allAlerts.where((a) => a.type == _filter).toList();

    if (filtered.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.notifications_off_outlined,
                color: AppTheme.textMuted, size: 48),
            const SizedBox(height: 12),
            Text(
              'No ${_filter == 'all' ? '' : _filter} alerts',
              style: const TextStyle(
                  color: AppTheme.textMuted, fontSize: 16),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: filtered.length,
      itemBuilder: (_, i) {
        final alert = filtered[i];
        return Dismissible(
          key: ValueKey(alert.id),
          direction: DismissDirection.endToStart,
          confirmDismiss: (_) => _confirmDelete(alert),
          onDismissed: (_) {
            setState(() => _alerts.removeWhere((a) => a.id == alert.id));
          },
          background: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              color: AppTheme.danger.withOpacity(0.15),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.danger.withOpacity(0.4)),
            ),
            alignment: Alignment.centerRight,
            child: const Icon(Icons.delete_rounded,
                color: AppTheme.danger, size: 24),
          ),
          child: _AlertCard(
            alert: alert,
            onTap: () async {
              if (!alert.isRead) SupabaseService.markAlertRead(alert.id);
              final wasDeleted = await Navigator.of(context).push<bool>(
                MaterialPageRoute(
                  builder: (_) => AlertDetailScreen(alert: alert),
                ),
              );
              if (wasDeleted == true && mounted) {
                setState(() => _alerts.removeWhere((a) => a.id == alert.id));
              } else if (mounted) {
                setState(() {}); // refresh the isRead dot after viewing
              }
            },
          ),
        );
      },
    );
  }

  Future<bool> _confirmDelete(AlertModel alert) async {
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
    );
    if (confirmed == true) {
      await SupabaseService.deleteAlert(alert.id);
      return true;
    }
    return false;
  }
}

class _AlertCard extends StatelessWidget {
  final AlertModel alert;
  final VoidCallback onTap;

  const _AlertCard({required this.alert, required this.onTap});

  Color get _severityColor {
    switch (alert.severity) {
      case 'critical': return AppTheme.danger;
      case 'warning': return AppTheme.warning;
      default: return AppTheme.primary;
    }
  }

  IconData get _icon {
    switch (alert.type) {
      case 'sos': return Icons.sos_rounded;
      case 'fall': return Icons.person_off_rounded;
      case 'battery': return Icons.battery_alert_rounded;
      case 'object': return Icons.visibility_rounded;
      case 'obstacle': return Icons.warning_rounded;
      default: return Icons.notifications_rounded;
    }
  }

  String _formatTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppTheme.surfaceElevated,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: alert.isRead
                ? AppTheme.border
                : _severityColor.withOpacity(0.4),
            width: alert.isRead ? 1 : 1.5,
          ),
          boxShadow: alert.isRead
              ? null
              : [
                  BoxShadow(
                    color: _severityColor.withOpacity(0.1),
                    blurRadius: 12,
                  ),
                ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: _severityColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(_icon, color: _severityColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          alert.title,
                          style: TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 14,
                            fontWeight: alert.isRead
                                ? FontWeight.w500
                                : FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          _formatTime(alert.createdAt),
                          style: const TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      alert.message,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    if (alert.latitude != null) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.location_on_rounded,
                              color: AppTheme.primary, size: 12),
                          const SizedBox(width: 4),
                          Text(
                            '${alert.latitude!.toStringAsFixed(4)}, ${alert.longitude!.toStringAsFixed(4)}',
                            style: const TextStyle(
                              color: AppTheme.primary,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (!alert.isRead)
                Container(
                  margin: const EdgeInsets.only(left: 8),
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: _severityColor,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                          color: _severityColor.withOpacity(0.5),
                          blurRadius: 6),
                    ],
                  ),
                ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right_rounded,
                  color: AppTheme.textMuted, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}
