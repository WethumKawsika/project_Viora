import 'dart:async';

import '../models/alert_model.dart';
import 'supabase_service.dart';

class AlertsPoller {
  Timer? _timer;
  final String userId;

  AlertsPoller(this.userId);

  void startPolling(void Function(List<AlertModel>) onUpdate) {
    _fetchLatestAlerts(onUpdate);

    _timer = Timer.periodic(const Duration(seconds: 5), (timer) {
      _fetchLatestAlerts(onUpdate);
    });
  }

  Future<void> _fetchLatestAlerts(void Function(List<AlertModel>) onUpdate) async {
    try {
      final alerts = await SupabaseService.fetchAlerts(userId);
      onUpdate(alerts);
    } catch (error) {
      // Ignore transient fetch failures and keep polling.
    }
  }

  void stopPolling() {
    _timer?.cancel();
    _timer = null;
  }
}