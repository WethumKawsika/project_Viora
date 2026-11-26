import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common_widgets.dart';
import '../../core/services/supabase_service.dart';
import '../../core/models/cane_data_model.dart';

class LiveTrackingScreen extends StatefulWidget {
  final String userId;
  const LiveTrackingScreen({super.key, required this.userId});

  @override
  State<LiveTrackingScreen> createState() => _LiveTrackingScreenState();
}

class _LiveTrackingScreenState extends State<LiveTrackingScreen> {
  late final String _userId; // from widget.userId, no longer hardcoded
  final MapController _mapController = MapController();
  bool _isFollowing = true;
  List<LatLng> _pathPoints = [];

  @override
  void initState() {
    super.initState();
    _userId = widget.userId;
    _loadLocationHistory();
  }

  void _loadLocationHistory() async {
    final history = await SupabaseService.getLocationHistory(_userId, days: 1);
    if (mounted) {
      setState(() {
        _pathPoints = history
            .map((h) => LatLng(h.latitude, h.longitude))
            .toList();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<CaneData>(
      stream: SupabaseService.caneDataStream(_userId),
      builder: (context, snapshot) {
        final data = snapshot.data ?? CaneData.empty();
        final position = LatLng(data.latitude, data.longitude);

        if (_isFollowing && snapshot.hasData) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            try {
              _mapController.move(position, 16);
            } catch (_) {}
          });
        }

        return Scaffold(
          backgroundColor: AppTheme.background,
          body: Stack(
            children: [
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: position,
                  initialZoom: 16,
                  onPositionChanged: (pos, hasGesture) {
                    if (hasGesture && _isFollowing) {
                      setState(() => _isFollowing = false);
                    }
                  },
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.smartcane.app',
                  ),
                  if (_pathPoints.length > 1)
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: _pathPoints,
                          color: AppTheme.primary.withOpacity(0.7),
                          strokeWidth: 3,
                        ),
                      ],
                    ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: position,
                        width: 60,
                        height: 60,
                        child: _PulsingMarker(),
                      ),
                    ],
                  ),
                ],
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppTheme.background,
                        AppTheme.background.withOpacity(0),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          GlowCard(
                            padding: const EdgeInsets.all(10),
                            borderRadius: 14,
                            child: const Icon(Icons.map_rounded,
                                color: AppTheme.primary, size: 22),
                          ),
                          const SizedBox(width: 12),
                          const Text(
                            'Live Tracking',
                            style: TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const Spacer(),
                          GestureDetector(
                            onTap: () {
                              setState(() => _isFollowing = true);
                              _mapController.move(position, 16);
                            },
                            child: GlowCard(
                              glowColor: _isFollowing
                                  ? AppTheme.primary
                                  : AppTheme.textMuted,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 10),
                              borderRadius: 14,
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.my_location_rounded,
                                    color: _isFollowing
                                        ? AppTheme.primary
                                        : AppTheme.textMuted,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Follow',
                                    style: TextStyle(
                                      color: _isFollowing
                                          ? AppTheme.primary
                                          : AppTheme.textMuted,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(24)),
                    border: const Border(
                        top: BorderSide(color: AppTheme.border)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.3),
                        blurRadius: 20,
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppTheme.border,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const Icon(Icons.location_on_rounded,
                              color: AppTheme.primary, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Current Location',
                                  style: TextStyle(
                                      color: AppTheme.textMuted, fontSize: 11),
                                ),
                                Text(
                                  '${data.latitude.toStringAsFixed(5)}, ${data.longitude.toStringAsFixed(5)}',
                                  style: const TextStyle(
                                    color: AppTheme.textPrimary,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          OnlineStatusDot(isOnline: data.isOnline),
                          const SizedBox(width: 6),
                          Text(
                            data.isOnline ? 'Live' : 'Offline',
                            style: TextStyle(
                              color: data.isOnline
                                  ? AppTheme.accent
                                  : AppTheme.textMuted,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          _TrackStat(
                            icon: Icons.directions_walk_rounded,
                            label: 'Steps',
                            value: '${data.steps}',
                            color: AppTheme.primary,
                          ),
                          _TrackStat(
                            icon: Icons.speed_rounded,
                            label: 'Distance',
                            value: '${(data.steps * 0.0008).toStringAsFixed(2)} km',
                            color: AppTheme.accent,
                          ),
                          _TrackStat(
                            icon: Icons.battery_full_rounded,
                            label: 'Battery',
                            value: '${data.battery}%',
                            color: AppTheme.warning,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      GestureDetector(
                        onTap: () {},
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            gradient: AppTheme.primaryGradient,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.share_rounded,
                                  color: Colors.white, size: 18),
                              SizedBox(width: 8),
                              Text(
                                'Share Live Location',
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
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ─── Pulsing Map Marker ───────────────────────────────────────────────────
class _PulsingMarker extends StatefulWidget {
  @override
  State<_PulsingMarker> createState() => _PulsingMarkerState();
}

class _PulsingMarkerState extends State<_PulsingMarker>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 60 * _ctrl.value,
            height: 60 * _ctrl.value,
            decoration: BoxDecoration(
              color: AppTheme.primary.withOpacity(0.15 * (1 - _ctrl.value)),
              shape: BoxShape.circle,
            ),
          ),
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: AppTheme.primary,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primary.withOpacity(0.5),
                  blurRadius: 10,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TrackStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _TrackStat({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              color: AppTheme.textMuted,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}