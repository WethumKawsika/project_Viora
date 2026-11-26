import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common_widgets.dart';
import '../../core/services/supabase_service.dart';
import '../../core/services/alerts_poller.dart';
import '../../core/models/cane_data_model.dart';
import '../../core/models/alert_model.dart';
import '../../core/router/app_router.dart';
import '../alerts/alerts_screen.dart';
import '../tracking/live_tracking_screen.dart';
import '../history/history_screen.dart';
import '../settings/settings_screen.dart';

class CaregiverDashboard extends StatefulWidget {
  const CaregiverDashboard({super.key, required this.userId});

  /// Null when this caregiver hasn't linked a blind user yet.
  final String? userId;

  @override
  State<CaregiverDashboard> createState() => _CaregiverDashboardState();
}

class _CaregiverDashboardState extends State<CaregiverDashboard>
    with TickerProviderStateMixin {
  int _currentIndex = 0;
  late AnimationController _headerAnim;
  late AnimationController _cardAnim;
  late final String? _userId;

  @override
  void initState() {
    super.initState();
    _userId = widget.userId;
    _headerAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();
    _cardAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..forward();
  }

  @override
  void dispose() {
    _headerAnim.dispose();
    _cardAnim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final userId = _userId;
    final needsBlindUser = const _NoBlindUserPlaceholder();

    final pages = [
      _DashboardHome(userId: userId, headerAnim: _headerAnim, cardAnim: _cardAnim),
      userId != null ? LiveTrackingScreen(userId: userId) : needsBlindUser,
      userId != null ? AlertsScreen(userId: userId) : needsBlindUser,
      userId != null ? HistoryScreen(userId: userId) : needsBlindUser,
      const SettingsScreen(),
    ];

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: CustomBottomNav(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        items: const [
          BottomNavItem(
            icon: Icons.dashboard_outlined,
            activeIcon: Icons.dashboard_rounded,
            label: 'Dashboard',
          ),
          BottomNavItem(
            icon: Icons.map_outlined,
            activeIcon: Icons.map_rounded,
            label: 'Tracking',
          ),
          BottomNavItem(
            icon: Icons.notifications_outlined,
            activeIcon: Icons.notifications_rounded,
            label: 'Alerts',
          ),
          BottomNavItem(
            icon: Icons.history_outlined,
            activeIcon: Icons.history_rounded,
            label: 'History',
          ),
          BottomNavItem(
            icon: Icons.settings_outlined,
            activeIcon: Icons.settings_rounded,
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}

// ─── Dashboard Home Content ───────────────────────────────────────────────
class _DashboardHome extends StatelessWidget {
  final String? userId;
  final AnimationController headerAnim;
  final AnimationController cardAnim;

  const _DashboardHome({
    required this.userId,
    required this.headerAnim,
    required this.cardAnim,
  });

  @override
  Widget build(BuildContext context) {
    final id = userId;
    if (id == null) {
      return Container(
        decoration: const BoxDecoration(gradient: AppTheme.bgGradient),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Row(
                  children: [
                    const Text(
                      'SmartCane',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const Spacer(),
                    _AddBlindUserButton(),
                  ],
                ),
              ),
              const Expanded(child: _NoBlindUserPlaceholder()),
            ],
          ),
        ),
      );
    }

    return StreamBuilder<CaneData>(
      stream: SupabaseService.caneDataStream(id),
      builder: (context, snapshot) {
        final data = snapshot.data ?? CaneData.empty();
        final isLoading = snapshot.connectionState == ConnectionState.waiting;

        return Container(
          decoration: const BoxDecoration(gradient: AppTheme.bgGradient),
          child: SafeArea(
            child: CustomScrollView(
              slivers: [
                // ── Header ──────────────────────────────────────────
                SliverToBoxAdapter(
                  child: AnimatedBuilder(
                    animation: headerAnim,
                    builder: (_, child) => Opacity(
                      opacity: headerAnim.value,
                      child: Transform.translate(
                        offset: Offset(0, 20 * (1 - headerAnim.value)),
                        child: child,
                      ),
                    ),
                    child: _buildHeader(context, data),
                  ),
                ),

                // ── SOS Alert Banner ─────────────────────────────────
                if (data.sosActive || data.fallDetected)
                  SliverToBoxAdapter(
                    child: _EmergencyBanner(
                      isSOS: data.sosActive,
                      isFall: data.fallDetected,
                    ),
                  ),

                // ── Quick Stats Grid ─────────────────────────────────
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      children: [
                        const SizedBox(height: 8),
                        _buildQuickStats(data, isLoading),
                        const SizedBox(height: 20),

                        // Obstacle Radar
                        ObstacleRadar(
                          front: data.frontObstacle,
                          left: data.leftObstacle,
                          right: data.rightObstacle,
                          frontDist: data.frontDistance,
                          leftDist: data.leftDistance,
                          rightDist: data.rightDistance,
                        ),
                        const SizedBox(height: 20),

                        // AI Detection Card
                        _AIDetectionCard(detectedObject: data.detectedObject),
                        const SizedBox(height: 20),

                        // Quick Actions
                        _QuickActionsCard(userId: id, data: data),
                        const SizedBox(height: 20),

                        // Recent Alerts
                        _RecentAlerts(userId: id),
                        const SizedBox(height: 100),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, CaneData data) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'SmartCane',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              Row(
                children: [
                  OnlineStatusDot(isOnline: data.isOnline),
                  const SizedBox(width: 6),
                  Text(
                    data.isOnline ? 'Device Online' : 'Device Offline',
                    style: TextStyle(
                      color: data.isOnline ? AppTheme.accent : AppTheme.textMuted,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const Spacer(),
          // Battery
          GlowCard(
            glowColor: AppTheme.primary,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            borderRadius: 14,
            child: BatteryIndicator(percentage: data.battery),
          ),
          const SizedBox(width: 10),
          // Add / switch blind user
          const _AddBlindUserButton(),
          const SizedBox(width: 10),
          // Notification bell
          _NotifBell(userId: userId!),
        ],
      ),
    );
  }

  Widget _buildQuickStats(CaneData data, bool loading) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: StatCard(
                label: 'Steps Today',
                value: loading ? '---' : _formatSteps(data.steps),
                subtitle: '\${(data.steps * 0.0008).toStringAsFixed(2)} km',
                icon: Icons.directions_walk_rounded,
                color: AppTheme.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatCard(
                label: 'Battery',
                value: loading ? '---' : '\${data.battery}%',
                subtitle: data.battery > 30 ? 'Good' : 'Low Battery!',
                icon: Icons.battery_charging_full_rounded,
                color: data.battery > 30 ? AppTheme.accent : AppTheme.danger,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: StatCard(
                label: 'GPS Location',
                value: 'Active',
                subtitle: '\${data.latitude.toStringAsFixed(3)}, \${data.longitude.toStringAsFixed(3)}',
                icon: Icons.location_on_rounded,
                color: AppTheme.secondary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatCard(
                label: 'Device Status',
                value: data.isOnline ? 'Online' : 'Offline',
                subtitle: 'Last sync: just now',
                icon: Icons.wifi_rounded,
                color: data.isOnline ? AppTheme.accent : AppTheme.textMuted,
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _formatSteps(int steps) {
    if (steps >= 1000) {
      return '${(steps / 1000).toStringAsFixed(1)}K';
    }
    return steps.toString();
  }
}

// ─── Emergency Banner ─────────────────────────────────────────────────────
class _EmergencyBanner extends StatefulWidget {
  final bool isSOS;
  final bool isFall;

  const _EmergencyBanner({required this.isSOS, required this.isFall});

  @override
  State<_EmergencyBanner> createState() => _EmergencyBannerState();
}

class _EmergencyBannerState extends State<_EmergencyBanner>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..repeat(reverse: true);
    HapticFeedback.heavyImpact();
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulseCtrl,
      builder: (_, __) {
        return Container(
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: AppTheme.dangerGradient,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: AppTheme.danger.withOpacity(0.3 + 0.2 * _pulseCtrl.value),
                blurRadius: 20,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Row(
            children: [
              const Icon(Icons.warning_rounded, color: Colors.white, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.isSOS ? '🚨 SOS Emergency!' : '⚠️ Fall Detected!',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'User needs immediate assistance',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton(
                onPressed: () {},
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppTheme.danger,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                child: const Text(
                  'Respond',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ─── AI Detection Card ────────────────────────────────────────────────────
class _AIDetectionCard extends StatelessWidget {
  final String detectedObject;

  const _AIDetectionCard({required this.detectedObject});

  IconData _iconFor(String obj) {
    switch (obj.toLowerCase()) {
      case 'person': return Icons.person_rounded;
      case 'car': return Icons.directions_car_rounded;
      case 'bus': return Icons.directions_bus_rounded;
      case 'dog': return Icons.pets_rounded;
      case 'door': return Icons.door_front_door_rounded;
      case 'stairs': return Icons.stairs_rounded;
      default: return Icons.visibility_rounded;
    }
  }

  Color _colorFor(String obj) {
    switch (obj.toLowerCase()) {
      case 'person': return AppTheme.primary;
      case 'car':
      case 'bus': return AppTheme.danger;
      case 'dog': return AppTheme.warning;
      case 'stairs': return AppTheme.secondary;
      default: return AppTheme.accent;
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasDetection = detectedObject.isNotEmpty;
    final color = hasDetection ? _colorFor(detectedObject) : AppTheme.textMuted;

    return GlowCard(
      glowColor: color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(title: '🤖 AI Object Detection'),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  hasDetection ? _iconFor(detectedObject) : Icons.search_rounded,
                  color: color,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasDetection ? detectedObject : 'No Object Detected',
                      style: TextStyle(
                        color: hasDetection ? AppTheme.textPrimary : AppTheme.textMuted,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      hasDetection ? 'Object detected ahead' : 'Scanning environment...',
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Object categories
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ['Person', 'Car', 'Bus', 'Dog', 'Door', 'Stairs'].map((obj) {
              final isActive = detectedObject.toLowerCase() == obj.toLowerCase();
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isActive
                      ? _colorFor(obj).withOpacity(0.2)
                      : AppTheme.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isActive ? _colorFor(obj) : AppTheme.border,
                  ),
                ),
                child: Text(
                  obj,
                  style: TextStyle(
                    color: isActive ? _colorFor(obj) : AppTheme.textMuted,
                    fontSize: 12,
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

// ─── Quick Actions Card ───────────────────────────────────────────────────
class _QuickActionsCard extends StatelessWidget {
  final String userId;
  final CaneData data;

  const _QuickActionsCard({required this.userId, required this.data});

  @override
  Widget build(BuildContext context) {
    return GlowCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(title: '⚡ Quick Actions'),
          const SizedBox(height: 16),
          Row(
            children: [
              _actionBtn(
                label: 'Track Live',
                icon: Icons.my_location_rounded,
                color: AppTheme.primary,
                onTap: () => Navigator.pushNamed(
                  context,
                  AppRouter.liveTracking,
                  arguments: userId,
                ),
              ),
              const SizedBox(width: 10),
              _actionBtn(
                label: 'Call User',
                icon: Icons.phone_rounded,
                color: AppTheme.accent,
                onTap: () {},
              ),
              const SizedBox(width: 10),
              _actionBtn(
                label: 'Alerts',
                icon: Icons.notifications_rounded,
                color: AppTheme.warning,
                onTap: () => Navigator.pushNamed(
                  context,
                  AppRouter.alerts,
                  arguments: userId,
                ),
              ),
              const SizedBox(width: 10),
              _actionBtn(
                label: 'History',
                icon: Icons.history_rounded,
                color: AppTheme.secondary,
                onTap: () => Navigator.pushNamed(
                  context,
                  AppRouter.history,
                  arguments: userId,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _actionBtn({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withOpacity(0.3)),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Recent Alerts ────────────────────────────────────────────────────────
class _RecentAlerts extends StatelessWidget {
  final String userId;

  const _RecentAlerts({required this.userId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<AlertModel>>(
      stream: SupabaseService.alertsStream(userId),
      builder: (context, snapshot) {
        final alerts = snapshot.data?.take(3).toList() ?? [];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(
              title: '🔔 Recent Alerts',
              action: 'View All',
              onAction: () => Navigator.pushNamed(
                context,
                AppRouter.alerts,
                arguments: userId,
              ),
            ),
            const SizedBox(height: 12),
            if (alerts.isEmpty)
              GlowCard(
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppTheme.accent.withOpacity(0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check_circle_rounded,
                          color: AppTheme.accent, size: 20),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'No recent alerts. All clear!',
                      style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
                    ),
                  ],
                ),
              )
            else
              ...alerts.map((a) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _AlertTile(alert: a),
                  )),
          ],
        );
      },
    );
  }
}

class _AlertTile extends StatelessWidget {
  final AlertModel alert;

  const _AlertTile({required this.alert});

  Color get _color {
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
      default: return Icons.notifications_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GlowCard(
      glowColor: _color,
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(_icon, color: _color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  alert.title,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  alert.message,
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _timeAgo(alert.createdAt),
                style: const TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 11,
                ),
              ),
              if (!alert.isRead)
                Container(
                  margin: const EdgeInsets.only(top: 4),
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _color,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}

// ─── Notification Bell ────────────────────────────────────────────────────
class _NotifBell extends StatefulWidget {
  final String userId;
  const _NotifBell({required this.userId});

  @override
  State<_NotifBell> createState() => _NotifBellState();
}

class _NotifBellState extends State<_NotifBell> {
  late final AlertsPoller _poller;
  List<AlertModel> _alerts = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _poller = AlertsPoller(widget.userId);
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final unread = _alerts.where((a) => !a.isRead).length;

    return Stack(
      children: [
        GlowCard(
          padding: const EdgeInsets.all(10),
          borderRadius: 14,
          child: const Icon(
            Icons.notifications_outlined,
            color: AppTheme.textPrimary,
            size: 22,
          ),
        ),
        if (_loading)
          const Positioned(
            right: 4,
            top: 4,
            child: SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppTheme.primary,
              ),
            ),
          )
        else if (unread > 0)
          Positioned(
            right: 4,
            top: 4,
            child: Container(
              width: 16,
              height: 16,
              decoration: const BoxDecoration(
                color: AppTheme.danger,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  '$unread',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ─── Add / Switch Blind User Button ───────────────────────────────────────
class _AddBlindUserButton extends StatelessWidget {
  const _AddBlindUserButton();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, AppRouter.linkBlindUser),
      child: GlowCard(
        glowColor: AppTheme.secondary,
        padding: const EdgeInsets.all(10),
        borderRadius: 14,
        child: const Icon(
          Icons.person_add_alt_1_rounded,
          color: AppTheme.textPrimary,
          size: 22,
        ),
      ),
    );
  }
}

// ─── Empty State: No Blind User Linked Yet ────────────────────────────────
class _NoBlindUserPlaceholder extends StatelessWidget {
  const _NoBlindUserPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primary.withOpacity(0.35),
                    blurRadius: 28,
                    spreadRadius: 4,
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: const Icon(Icons.person_add_alt_1_rounded,
                  color: Colors.white, size: 42),
            ),
            const SizedBox(height: 22),
            const Text(
              'No Blind User Linked Yet',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Add a blind user using the email they logged into the '
              'app with, to start monitoring their SmartCane.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 14,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: () => Navigator.pushNamed(context, AppRouter.linkBlindUser),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 28, vertical: 16),
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primary.withOpacity(0.4),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.person_add_alt_1_rounded,
                        color: Colors.white, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Add Blind User',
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
          ],
        ),
      ),
    );
  }
}
