import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common_widgets.dart';
import '../../core/services/supabase_service.dart';
import '../../core/models/cane_data_model.dart';

class BlindDashboard extends StatefulWidget {
  const BlindDashboard({super.key});

  @override
  State<BlindDashboard> createState() => _BlindDashboardState();
}

class _BlindDashboardState extends State<BlindDashboard>
    with TickerProviderStateMixin {
  final String _userId = 'demo-user-id';
  late AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<CaneData>(
      stream: SupabaseService.caneDataStream(_userId),
      builder: (context, snapshot) {
        final data = snapshot.data ?? CaneData.empty();

        return Scaffold(
          backgroundColor: AppTheme.background,
          body: Container(
            decoration: const BoxDecoration(gradient: AppTheme.bgGradient),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    // Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'SmartCane',
                          style: TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        BatteryIndicator(percentage: data.battery),
                      ],
                    ),
                    const SizedBox(height: 30),

                    // SOS Button (BIG)
                    AnimatedBuilder(
                      animation: _pulseCtrl,
                      builder: (_, __) => GestureDetector(
                        onLongPress: () => _triggerSOS(context, data),
                        child: Container(
                          width: double.infinity,
                          height: 160,
                          decoration: BoxDecoration(
                            gradient: const RadialGradient(
                              colors: [Color(0xFFFF4444), Color(0xFFB91C1C)],
                            ),
                            borderRadius: BorderRadius.circular(28),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.danger.withOpacity(
                                    0.3 + 0.2 * _pulseCtrl.value),
                                blurRadius: 30 + 10 * _pulseCtrl.value,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.sos_rounded,
                                  color: Colors.white, size: 60),
                              SizedBox(height: 8),
                              Text(
                                'HOLD FOR SOS',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 2,
                                ),
                              ),
                              Text(
                                'Hold 2 seconds to send emergency',
                                style: TextStyle(
                                    color: Colors.white70, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Status Cards
                    Row(
                      children: [
                        Expanded(
                          child: _BigStatCard(
                            icon: Icons.directions_walk_rounded,
                            value: '${data.steps}',
                            label: 'Steps',
                            color: AppTheme.primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _BigStatCard(
                            icon: Icons.gps_fixed_rounded,
                            value: data.isOnline ? 'ON' : 'OFF',
                            label: 'GPS',
                            color: AppTheme.accent,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Obstacle Status
                    _ObstacleStatus(data: data),
                    const SizedBox(height: 12),

                    // AI Detection
                    if (data.detectedObject.isNotEmpty)
                      _DetectionAlert(object: data.detectedObject),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _triggerSOS(BuildContext context, CaneData data) async {
    HapticFeedback.heavyImpact();
    await SupabaseService.triggerSOS(_userId, data.latitude, data.longitude);
    if (mounted) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: AppTheme.surfaceElevated,
          title: const Text('SOS Sent', style: TextStyle(color: AppTheme.textPrimary)),
          content: const Text(
            'Emergency alert sent to your caregivers.',
            style: TextStyle(color: AppTheme.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK', style: TextStyle(color: AppTheme.primary)),
            ),
          ],
        ),
      );
    }
  }
}

class _BigStatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  const _BigStatCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return GlowCard(
      glowColor: color,
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      child: Column(
        children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

class _ObstacleStatus extends StatelessWidget {
  final CaneData data;

  const _ObstacleStatus({required this.data});

  @override
  Widget build(BuildContext context) {
    final hasObstacle = data.frontObstacle || data.leftObstacle || data.rightObstacle;
    return GlowCard(
      glowColor: hasObstacle ? AppTheme.warning : AppTheme.accent,
      child: Row(
        children: [
          Icon(
            hasObstacle ? Icons.warning_rounded : Icons.check_circle_rounded,
            color: hasObstacle ? AppTheme.warning : AppTheme.accent,
            size: 32,
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                hasObstacle ? 'Obstacle Detected!' : 'Path Clear',
                style: TextStyle(
                  color: hasObstacle ? AppTheme.warning : AppTheme.accent,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                hasObstacle
                    ? '${data.frontObstacle ? "Front " : ""}${data.leftObstacle ? "Left " : ""}${data.rightObstacle ? "Right" : ""}'
                    : 'No obstacles nearby',
                style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DetectionAlert extends StatelessWidget {
  final String object;
  const _DetectionAlert({required this.object});

  @override
  Widget build(BuildContext context) {
    return GlowCard(
      glowColor: AppTheme.secondary,
      child: Row(
        children: [
          const Icon(Icons.visibility_rounded,
              color: AppTheme.secondary, size: 28),
          const SizedBox(width: 14),
          Text(
            '$object detected ahead',
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
