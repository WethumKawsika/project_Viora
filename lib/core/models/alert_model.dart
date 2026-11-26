// ─── AlertModel ───────────────────────────────────────────────────────────
class AlertModel {
  final String id;
  final String userId;
  final String type; // sos | fall | obstacle | battery | object
  final String title;
  final String message;
  final double? latitude;
  final double? longitude;
  final String severity; // critical | warning | info
  final bool isRead;
  final DateTime createdAt;

  AlertModel({
    required this.id,
    required this.userId,
    required this.type,
    required this.title,
    required this.message,
    this.latitude,
    this.longitude,
    required this.severity,
    required this.isRead,
    required this.createdAt,
  });

  factory AlertModel.fromJson(Map<String, dynamic> json) {
    return AlertModel(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      type: json['type'] ?? '',
      title: json['title'] ?? '',
      message: json['message'] ?? '',
      latitude: json['latitude']?.toDouble(),
      longitude: json['longitude']?.toDouble(),
      severity: json['severity'] ?? 'info',
      isRead: json['is_read'] ?? false,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
    );
  }

  /// Google Maps link for this alert's location, or null if the alert
  /// has no coordinates (e.g. a battery alert).
  String? get mapsUrl => (latitude != null && longitude != null)
      ? 'https://www.google.com/maps?q=$latitude,$longitude'
      : null;

  Map<String, dynamic> toJson() => {
        'user_id': userId,
        'type': type,
        'title': title,
        'message': message,
        'latitude': latitude,
        'longitude': longitude,
        'severity': severity,
        'is_read': isRead,
        'created_at': createdAt.toIso8601String(),
      };
}

// ─── LocationHistory Model ─────────────────────────────────────────────────
class LocationHistory {
  final String id;
  final String userId;
  final double latitude;
  final double longitude;
  final DateTime recordedAt;

  LocationHistory({
    required this.id,
    required this.userId,
    required this.latitude,
    required this.longitude,
    required this.recordedAt,
  });

  factory LocationHistory.fromJson(Map<String, dynamic> json) {
    return LocationHistory(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      latitude: (json['latitude'] ?? 0.0).toDouble(),
      longitude: (json['longitude'] ?? 0.0).toDouble(),
      recordedAt: json['recorded_at'] != null
          ? DateTime.parse(json['recorded_at'])
          : DateTime.now(),
    );
  }
}
