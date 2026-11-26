// ─── CaneData Model ───────────────────────────────────────────────────────
class CaneData {
  final String id;
  final String userId;
  final double latitude;
  final double longitude;
  final int steps;
  final int battery;
  final bool sosActive;
  final bool fallDetected;
  final String detectedObject;
  final bool frontObstacle;
  final bool leftObstacle;
  final bool rightObstacle;
  final double frontDistance;
  final double leftDistance;
  final double rightDistance;
  final DateTime updatedAt;
  final bool isOnline;

  CaneData({
    required this.id,
    required this.userId,
    required this.latitude,
    required this.longitude,
    required this.steps,
    required this.battery,
    required this.sosActive,
    required this.fallDetected,
    required this.detectedObject,
    required this.frontObstacle,
    required this.leftObstacle,
    required this.rightObstacle,
    required this.frontDistance,
    required this.leftDistance,
    required this.rightDistance,
    required this.updatedAt,
    required this.isOnline,
  });

  factory CaneData.fromJson(Map<String, dynamic> json) {
    return CaneData(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      latitude: (json['latitude'] ?? 0.0).toDouble(),
      longitude: (json['longitude'] ?? 0.0).toDouble(),
      steps: json['steps'] ?? 0,
      battery: json['battery'] ?? 0,
      sosActive: json['sos'] ?? false,
      fallDetected: json['fall'] ?? false,
      detectedObject: json['detected_object'] ?? '',
      frontObstacle: json['front_obstacle'] ?? false,
      leftObstacle: json['left_obstacle'] ?? false,
      rightObstacle: json['right_obstacle'] ?? false,
      frontDistance: (json['front_distance'] ?? 0.0).toDouble(),
      leftDistance: (json['left_distance'] ?? 0.0).toDouble(),
      rightDistance: (json['right_distance'] ?? 0.0).toDouble(),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'])
          : DateTime.now(),
      isOnline: json['is_online'] ?? false,
    );
  }

  factory CaneData.empty() {
    return CaneData(
      id: '',
      userId: '',
      latitude: 7.208,
      longitude: 79.835,
      steps: 0,
      battery: 0,
      sosActive: false,
      fallDetected: false,
      detectedObject: '',
      frontObstacle: false,
      leftObstacle: false,
      rightObstacle: false,
      frontDistance: 0,
      leftDistance: 0,
      rightDistance: 0,
      updatedAt: DateTime.now(),
      isOnline: false,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'latitude': latitude,
        'longitude': longitude,
        'steps': steps,
        'battery': battery,
        'sos': sosActive,
        'fall': fallDetected,
        'detected_object': detectedObject,
        'front_obstacle': frontObstacle,
        'left_obstacle': leftObstacle,
        'right_obstacle': rightObstacle,
        'front_distance': frontDistance,
        'left_distance': leftDistance,
        'right_distance': rightDistance,
        'updated_at': updatedAt.toIso8601String(),
        'is_online': isOnline,
      };
}
