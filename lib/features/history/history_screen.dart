import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common_widgets.dart';
import '../../core/services/supabase_service.dart';
import '../../core/models/alert_model.dart';

class HistoryScreen extends StatefulWidget {
  final String userId;
  const HistoryScreen({super.key, required this.userId});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen>
    with SingleTickerProviderStateMixin {
  late final String _userId; // from widget.userId, no longer hardcoded
  late TabController _tabCtrl;
  List<Map<String, dynamic>> _stepHistory = [];
  List<LocationHistory> _locationHistory = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _userId = widget.userId;
    _tabCtrl = TabController(length: 3, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final steps = await SupabaseService.getStepHistory(_userId);
      final locations = await SupabaseService.getLocationHistory(_userId);
      if (mounted) {
        setState(() {
          // NOTE: demo fallbacks left in place so the UI isn't empty during
          // development. Remove _demoSteps()/_demoLocations() fallbacks once
          // real hardware data is confirmed flowing in, so a real empty
          // state isn't masked by fake data.
          _stepHistory = steps.isNotEmpty ? steps : _demoSteps();
          _locationHistory = locations.isNotEmpty ? locations : _demoLocations();
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _stepHistory = _demoSteps();
          _locationHistory = _demoLocations();
          _loading = false;
        });
      }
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Text(
                  'History',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: TabBar(
                  controller: _tabCtrl,
                  indicator: BoxDecoration(
                    color: AppTheme.primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  indicatorSize: TabBarIndicatorSize.tab,
                  labelColor: Colors.white,
                  unselectedLabelColor: AppTheme.textMuted,
                  labelStyle: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700),
                  unselectedLabelStyle: const TextStyle(fontSize: 13),
                  dividerColor: Colors.transparent,
                  tabs: const [
                    Tab(text: 'Steps'),
                    Tab(text: 'Location'),
                    Tab(text: 'Emergency'),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: _loading
                    ? const Center(
                        child: CircularProgressIndicator(
                            color: AppTheme.primary))
                    : TabBarView(
                        controller: _tabCtrl,
                        children: [
                          _StepsTab(stepHistory: _stepHistory),
                          _LocationTab(locations: _locationHistory),
                          _EmergencyTab(userId: _userId),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Map<String, dynamic>> _demoSteps() {
    final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final counts = [4200, 6800, 3100, 7500, 5600, 8900, 3245];
    return List.generate(7, (i) => {'date': days[i], 'steps': counts[i]});
  }

  List<LocationHistory> _demoLocations() {
    return List.generate(
      8,
      (i) => LocationHistory(
        id: '$i',
        userId: _userId,
        latitude: 7.208 + (i * 0.001),
        longitude: 79.835 + (i * 0.001),
        recordedAt: DateTime.now().subtract(Duration(hours: i * 2)),
      ),
    );
  }
}

// ─── Steps Tab ────────────────────────────────────────────────────────────
class _StepsTab extends StatelessWidget {
  final List<Map<String, dynamic>> stepHistory;

  const _StepsTab({required this.stepHistory});

  @override
  Widget build(BuildContext context) {
    if (stepHistory.isEmpty) {
      return const Center(
        child: Text('No step data', style: TextStyle(color: AppTheme.textMuted)),
      );
    }

    final maxSteps = stepHistory
        .map((e) => (e['steps'] as int))
        .reduce((a, b) => a > b ? a : b)
        .toDouble();

    final totalSteps =
        stepHistory.fold<int>(0, (sum, e) => sum + (e['steps'] as int));
    final avgSteps = totalSteps ~/ stepHistory.length;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: GlowCard(
                  glowColor: AppTheme.primary,
                  child: Column(
                    children: [
                      const Icon(Icons.directions_walk_rounded,
                          color: AppTheme.primary, size: 24),
                      const SizedBox(height: 8),
                      Text(
                        _format(totalSteps),
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Text('Total Steps',
                          style: TextStyle(
                              color: AppTheme.textMuted, fontSize: 11)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GlowCard(
                  glowColor: AppTheme.accent,
                  child: Column(
                    children: [
                      const Icon(Icons.trending_up_rounded,
                          color: AppTheme.accent, size: 24),
                      const SizedBox(height: 8),
                      Text(
                        _format(avgSteps),
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Text('Daily Avg',
                          style: TextStyle(
                              color: AppTheme.textMuted, fontSize: 11)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          GlowCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Weekly Steps',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 200,
                  child: BarChart(
                    BarChartData(
                      alignment: BarChartAlignment.spaceAround,
                      maxY: maxSteps * 1.2,
                      barTouchData: BarTouchData(
                        touchTooltipData: BarTouchTooltipData(
                          getTooltipItem: (group, _, rod, __) {
                            return BarTooltipItem(
                              '${stepHistory[group.x]['date']}\n${_format(rod.toY.toInt())}',
                              const TextStyle(
                                color: AppTheme.primary,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            );
                          },
                        ),
                      ),
                      titlesData: FlTitlesData(
                        show: true,
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (val, _) {
                              final i = val.toInt();
                              if (i >= 0 && i < stepHistory.length) {
                                return Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(
                                    stepHistory[i]['date'].toString(),
                                    style: const TextStyle(
                                      color: AppTheme.textMuted,
                                      fontSize: 11,
                                    ),
                                  ),
                                );
                              }
                              return const SizedBox();
                            },
                          ),
                        ),
                        leftTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                      ),
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: maxSteps / 4,
                        getDrawingHorizontalLine: (_) => FlLine(
                          color: AppTheme.border,
                          strokeWidth: 1,
                          dashArray: [4, 4],
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      barGroups: stepHistory.asMap().entries.map((entry) {
                        return BarChartGroupData(
                          x: entry.key,
                          barRods: [
                            BarChartRodData(
                              toY: (entry.value['steps'] as int).toDouble(),
                              gradient: const LinearGradient(
                                colors: [AppTheme.primary, AppTheme.secondary],
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                              ),
                              width: 22,
                              borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(6)),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  String _format(int n) {
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
    return '$n';
  }
}

// ─── Location Tab ─────────────────────────────────────────────────────────
class _LocationTab extends StatelessWidget {
  final List<LocationHistory> locations;

  const _LocationTab({required this.locations});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: locations.length,
      itemBuilder: (_, i) {
        final loc = locations[i];
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          child: GlowCard(
            glowColor: AppTheme.secondary,
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppTheme.secondary.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.location_on_rounded,
                      color: AppTheme.secondary, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${loc.latitude.toStringAsFixed(5)}, ${loc.longitude.toStringAsFixed(5)}',
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _format(loc.recordedAt),
                        style: const TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded,
                    color: AppTheme.textMuted, size: 20),
              ],
            ),
          ),
        );
      },
    );
  }

  String _format(DateTime dt) {
    return '${dt.day}/${dt.month}/${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }
}

// ─── Emergency Tab ────────────────────────────────────────────────────────
class _EmergencyTab extends StatelessWidget {
  final String userId;

  const _EmergencyTab({required this.userId});

  @override
  Widget build(BuildContext context) {
    final demoEmergencies = [
      {
        'type': 'SOS',
        'time': DateTime.now().subtract(const Duration(days: 1)),
        'location': '7.2080, 79.8350',
        'resolved': true,
      },
      {
        'type': 'Fall',
        'time': DateTime.now().subtract(const Duration(days: 3)),
        'location': '7.2095, 79.8362',
        'resolved': true,
      },
      {
        'type': 'SOS',
        'time': DateTime.now().subtract(const Duration(days: 7)),
        'location': '7.2071, 79.8341',
        'resolved': true,
      },
    ];

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: demoEmergencies.length,
      itemBuilder: (_, i) {
        final e = demoEmergencies[i];
        final type = e['type'] as String;
        final isSOS = type == 'SOS';

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          child: GlowCard(
            glowColor: AppTheme.danger,
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: AppTheme.danger.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    isSOS ? Icons.sos_rounded : Icons.person_off_rounded,
                    color: AppTheme.danger,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            type == 'SOS' ? '🚨 SOS Emergency' : '⚠️ Fall Detected',
                            style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppTheme.accent.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'Resolved',
                              style: TextStyle(
                                color: AppTheme.accent,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '📍 ${e['location']}',
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        _format(e['time'] as DateTime),
                        style: const TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _format(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inDays == 1) return 'Yesterday';
    return '${diff.inDays} days ago';
  }
}