import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/cane_data_model.dart';
import '../models/alert_model.dart';
import '../models/location_history_model.dart';

class SupabaseService {
  static final SupabaseClient _client = Supabase.instance.client;

  // ─── Polling-based stream of cane data (no Realtime needed) ──────────────
  static Stream<CaneData> caneDataStream(String userId) {
    Timer? timer;
    late StreamController<CaneData> controller;

    Future<void> poll() async {
      try {
        final data = await getLatestCaneData(userId);
        if (!controller.isClosed) controller.add(data);
      } catch (_) {
        if (!controller.isClosed) controller.add(CaneData.empty());
      }
    }

    controller = StreamController<CaneData>(
      onListen: () {
        poll();
        timer = Timer.periodic(const Duration(seconds: 5), (_) => poll());
      },
      onCancel: () => timer?.cancel(),
    );

    return controller.stream;
  }

  // ─── Get latest cane data ─────────────────────────────────────────────────
  static Future<CaneData> getLatestCaneData(String userId) async {
    final res = await _client
        .from('cane_data')
        .select()
        .eq('user_id', userId)
        .order('updated_at', ascending: false)
        .limit(1)
        .maybeSingle(); // .single() throws if no row exists yet - maybeSingle is safer

    return res != null ? CaneData.fromJson(res) : CaneData.empty();
  }

  // ─── Update cane data (from ESP32) ────────────────────────────────────────
  static Future<void> updateCaneData(String userId, Map<String, dynamic> data) async {
    // IMPORTANT: onConflict must be set to 'user_id'. Without it, Postgrest
    // resolves conflicts against the table's primary key ('id'), which is
    // never supplied here, so every call was treated as a fresh INSERT and
    // failed with "duplicate key value violates unique constraint
    // cane_data_user_id_key" once a row for this user already existed.
    // That silently broke ALL location/step/battery updates from the blind
    // user's device after the very first one.
    await _client.from('cane_data').upsert(
      {
        'user_id': userId,
        ...data,
        'updated_at': DateTime.now().toIso8601String(),
      },
      onConflict: 'user_id',
    );
  }

  // ─── Alerts (polling-based, no Realtime needed) ───────────────────────────
  static Stream<List<AlertModel>> alertsStream(String userId) {
    Timer? timer;
    late StreamController<List<AlertModel>> controller;

    Future<void> poll() async {
      try {
        final alerts = await getAlerts(userId, limit: 50);
        if (!controller.isClosed) controller.add(alerts);
      } catch (_) {
        if (!controller.isClosed) controller.add([]);
      }
    }

    controller = StreamController<List<AlertModel>>(
      onListen: () {
        poll();
        timer = Timer.periodic(const Duration(seconds: 5), (_) => poll());
      },
      onCancel: () => timer?.cancel(),
    );

    return controller.stream;
  }

  static Future<List<AlertModel>> getAlerts(String userId, {int limit = 20}) async {
    final res = await _client
        .from('alerts')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .limit(limit);
    return (res as List).map((r) => AlertModel.fromJson(r)).toList();
  }

  static Future<List<AlertModel>> fetchAlerts(String userId) async {
    return getAlerts(userId, limit: 10);
  }

  static Future<void> insertAlert(AlertModel alert) async {
    await _client.from('alerts').insert(alert.toJson());
  }

  static Future<void> markAlertRead(String alertId) async {
    await _client.from('alerts').update({'is_read': true}).eq('id', alertId);
  }

  static Future<void> markAllAlertsRead(String userId) async {
    await _client
        .from('alerts')
        .update({'is_read': true})
        .eq('user_id', userId)
        .eq('is_read', false);
  }

  static Future<void> deleteAlert(String alertId) async {
    await _client.from('alerts').delete().eq('id', alertId);
  }

  /// Fetches a single alert by id - used when a push notification is
  /// tapped, so the Alert Detail screen always shows the freshest data
  /// straight from the database rather than trusting the FCM payload.
  static Future<AlertModel?> getAlertById(String alertId) async {
    final res = await _client
        .from('alerts')
        .select()
        .eq('id', alertId)
        .maybeSingle();
    if (res == null) return null;
    return AlertModel.fromJson(res);
  }

  // ─── Location History ─────────────────────────────────────────────────────
  static Future<List<LocationHistory>> getLocationHistory(
      String userId, {int days = 7}) async {
    final since = DateTime.now().subtract(Duration(days: days));
    final res = await _client
        .from('location_history')
        .select()
        .eq('user_id', userId)
        .gte('recorded_at', since.toIso8601String())
        .order('recorded_at', ascending: false);
    return (res as List).map((r) => LocationHistory.fromJson(r)).toList();
  }

  static Future<void> saveLocation(String userId, double lat, double lng) async {
    await _client.from('location_history').insert({
      'user_id': userId,
      'latitude': lat,
      'longitude': lng,
      'recorded_at': DateTime.now().toIso8601String(),
    });
  }

  // ─── Step History ─────────────────────────────────────────────────────────
  static Future<List<Map<String, dynamic>>> getStepHistory(
      String userId, {int days = 7}) async {
    final since = DateTime.now().subtract(Duration(days: days));
    final res = await _client
        .from('step_history')
        .select('date, steps')
        .eq('user_id', userId)
        .gte('date', since.toIso8601String())
        .order('date');
    return (res as List).cast<Map<String, dynamic>>();
  }

  // ─── SOS ──────────────────────────────────────────────────────────────────
  static Future<void> triggerSOS(String userId, double lat, double lng) async {
    await _client.from('alerts').insert({
      'user_id': userId,
      'type': 'sos',
      'title': 'SOS Emergency',
      'message': 'Emergency! User needs immediate help.',
      'latitude': lat,
      'longitude': lng,
      'severity': 'critical',
      'is_read': false,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  // ─── Auth ─────────────────────────────────────────────────────────────────
  static Future<AuthResponse> signIn(String email, String password) async {
    return await _client.auth.signInWithPassword(email: email, password: password);
  }

  static Future<void> signOut() async {
    await _client.auth.signOut();
  }

  static User? get currentUser => _client.auth.currentUser;

  // ─── Caregiver Links ──────────────────────────────────────────────────────
  static Future<String?> getLinkedBlindUserId(String caregiverId) async {
    try {
      final res = await _client
          .from('caregiver_blind_users')
          .select('blind_user_id')
          .eq('caregiver_id', caregiverId)
          .maybeSingle();
      return res != null ? res['blind_user_id'] as String? : null;
    } catch (_) {
      return null;
    }
  }

  static Future<bool> hasCaneData(String userId) async {
    try {
      final res = await _client
          .from('cane_data')
          .select('id')
          .eq('user_id', userId)
          .maybeSingle();
      return res != null;
    } catch (_) {
      return false;
    }
  }

  static Future<void> initializeCaneData(String userId) async {
    if (await hasCaneData(userId)) return;

    await _client.from('cane_data').insert({
      'user_id': userId,
      'latitude': 0.0,
      'longitude': 0.0,
      'steps': 0,
      'battery': 0,
      'sos': false,
      'fall': false,
      'detected_object': '',
      'front_obstacle': false,
      'left_obstacle': false,
      'right_obstacle': false,
      'front_distance': 0.0,
      'left_distance': 0.0,
      'right_distance': 0.0,
      'is_online': false,
      'updated_at': DateTime.now().toIso8601String(),
    });
  }
}

/*
import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/cane_data_model.dart';
import '../models/alert_model.dart';
import '../models/location_history_model.dart';

class SupabaseService {
  static final SupabaseClient _client = Supabase.instance.client;

  // ─── Update Cane Data (Preserve Existing Fields) ──────────────────────
  static Future<void> updateCaneData(String userId, Map<String, dynamic> data) async {
    // Get existing data first to preserve other fields
    final existing = await getLatestCaneData(userId);
    
    final updatedData = {
      'user_id': userId,
      'latitude': data['latitude'] ?? existing.latitude,
      'longitude': data['longitude'] ?? existing.longitude,
      'steps': data['steps'] ?? existing.steps,
      'battery': data['battery'] ?? existing.battery,
      'sos': data['sos'] ?? existing.sosActive,
      'fall': data['fall'] ?? existing.fallDetected,
      'detected_object': data['detected_object'] ?? existing.detectedObject,
      'front_obstacle': data['front_obstacle'] ?? existing.frontObstacle,
      'left_obstacle': data['left_obstacle'] ?? existing.leftObstacle,
      'right_obstacle': data['right_obstacle'] ?? existing.rightObstacle,
      'front_distance': data['front_distance'] ?? existing.frontDistance,
      'left_distance': data['left_distance'] ?? existing.leftDistance,
      'right_distance': data['right_distance'] ?? existing.rightDistance,
      'is_online': data['is_online'] ?? existing.isOnline,
      'updated_at': DateTime.now().toIso8601String(),
    };

    await _client.from('cane_data').upsert(updatedData);
  }

  // ─── Get Latest Cane Data ─────────────────────────────────────────────
  static Future<CaneData> getLatestCaneData(String userId) async {
    try {
      final res = await _client
          .from('cane_data')
          .select()
          .eq('user_id', userId)
          .order('updated_at', ascending: false)
          .limit(1)
          .maybeSingle();

      return res != null ? CaneData.fromJson(res) : CaneData.empty();
    } catch (e) {
      print('❌ Error getting cane data: $e');
      return CaneData.empty();
    }
  }

  // ─── Check if User Has Data ───────────────────────────────────────────
  static Future<bool> hasCaneData(String userId) async {
    try {
      final res = await _client
          .from('cane_data')
          .select('id')
          .eq('user_id', userId)
          .maybeSingle();
      return res != null;
    } catch (_) {
      return false;
    }
  }

  // ─── Initialize Cane Data for New User ────────────────────────────────
  static Future<void> initializeCaneData(String userId) async {
    final exists = await hasCaneData(userId);
    if (!exists) {
      await _client.from('cane_data').insert({
        'user_id': userId,
        'latitude': 0.0,
        'longitude': 0.0,
        'steps': 0,
        'battery': 0,
        'sos': false,
        'fall': false,
        'detected_object': '',
        'front_obstacle': false,
        'left_obstacle': false,
        'right_obstacle': false,
        'front_distance': 0.0,
        'left_distance': 0.0,
        'right_distance': 0.0,
        'is_online': false,
        'updated_at': DateTime.now().toIso8601String(),
      });
    }
  }

  // ─── Polling-based stream of cane data ────────────────────────────────
  static Stream<CaneData> caneDataStream(String userId) {
    Timer? timer;
    late StreamController<CaneData> controller;

    Future<void> poll() async {
      try {
        final data = await getLatestCaneData(userId);
        if (!controller.isClosed) controller.add(data);
      } catch (_) {
        if (!controller.isClosed) controller.add(CaneData.empty());
      }
    }

    controller = StreamController<CaneData>(
      onListen: () {
        poll();
        timer = Timer.periodic(const Duration(seconds: 5), (_) => poll());
      },
      onCancel: () => timer?.cancel(),
    );

    return controller.stream;
  }

  // ─── Alerts ─────────────────────────────────────────────────────────────
  static Stream<List<AlertModel>> alertsStream(String userId) {
    Timer? timer;
    late StreamController<List<AlertModel>> controller;

    Future<void> poll() async {
      try {
        final alerts = await getAlerts(userId, limit: 50);
        if (!controller.isClosed) controller.add(alerts);
      } catch (_) {
        if (!controller.isClosed) controller.add([]);
      }
    }

    controller = StreamController<List<AlertModel>>(
      onListen: () {
        poll();
        timer = Timer.periodic(const Duration(seconds: 5), (_) => poll());
      },
      onCancel: () => timer?.cancel(),
    );

    return controller.stream;
  }

  static Future<List<AlertModel>> getAlerts(String userId, {int limit = 20}) async {
    try {
      final res = await _client
          .from('alerts')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .limit(limit);
      return (res as List).map((r) => AlertModel.fromJson(r)).toList();
    } catch (e) {
      print('❌ Error getting alerts: $e');
      return [];
    }
  }

  static Future<List<AlertModel>> fetchAlerts(String userId) async {
    return getAlerts(userId, limit: 10);
  }

  static Future<void> insertAlert(AlertModel alert) async {
    await _client.from('alerts').insert(alert.toJson());
  }

  static Future<void> markAlertRead(String alertId) async {
    await _client.from('alerts').update({'is_read': true}).eq('id', alertId);
  }

  // ─── Location History ──────────────────────────────────────────────────
  static Future<List<LocationHistory>> getLocationHistory(
      String userId, {int days = 7}) async {
    try {
      final since = DateTime.now().subtract(Duration(days: days));
      final res = await _client
          .from('location_history')
          .select()
          .eq('user_id', userId)
          .gte('recorded_at', since.toIso8601String())
          .order('recorded_at', ascending: false);
      return (res as List).map((r) => LocationHistory.fromJson(r)).toList();
    } catch (e) {
      print('❌ Error getting location history: $e');
      return [];
    }
  }

  static Future<void> saveLocation(String userId, double lat, double lng) async {
    try {
      await _client.from('location_history').insert({
        'user_id': userId,
        'latitude': lat,
        'longitude': lng,
        'recorded_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      print('❌ Error saving location: $e');
    }
  }

  // ─── Step History ──────────────────────────────────────────────────────
  static Future<List<Map<String, dynamic>>> getStepHistory(
      String userId, {int days = 7}) async {
    try {
      final since = DateTime.now().subtract(Duration(days: days));
      final res = await _client
          .from('step_history')
          .select('date, steps')
          .eq('user_id', userId)
          .gte('date', since.toIso8601String())
          .order('date');
      return (res as List).cast<Map<String, dynamic>>();
    } catch (e) {
      print('❌ Error getting step history: $e');
      return [];
    }
  }

  // ─── SOS ───────────────────────────────────────────────────────────────
  static Future<void> triggerSOS(String userId, double lat, double lng) async {
    await _client.from('alerts').insert({
      'user_id': userId,
      'type': 'sos',
      'title': 'SOS Emergency',
      'message': 'Emergency! User needs immediate help.',
      'latitude': lat,
      'longitude': lng,
      'severity': 'critical',
      'is_read': false,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  // ─── Auth ──────────────────────────────────────────────────────────────
  static Future<AuthResponse> signIn(String email, String password) async {
    return await _client.auth.signInWithPassword(email: email, password: password);
  }

  static Future<void> signOut() async {
    await _client.auth.signOut();
  }

  static User? get currentUser => _client.auth.currentUser;

  // ─── Caregiver Links ───────────────────────────────────────────────────
  static Future<String?> getLinkedBlindUserId(String caregiverId) async {
    try {
      final res = await _client
          .from('caregiver_blind_users')
          .select('blind_user_id')
          .eq('caregiver_id', caregiverId)
          .maybeSingle();
      return res != null ? res['blind_user_id'] as String? : null;
    } catch (_) {
      return null;
    }
  }
}
*/