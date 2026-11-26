import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

class LocationPoller {
  Timer? _timer;
  final String userId;

  LocationPoller(this.userId);

  void startPolling(void Function(Map<String, dynamic>) onUpdate) {
    _fetchLatestData(onUpdate);

    _timer = Timer.periodic(const Duration(seconds: 5), (timer) {
      _fetchLatestData(onUpdate);
    });
  }

  Future<void> _fetchLatestData(void Function(Map<String, dynamic>) onUpdate) async {
    try {
      final response = await Supabase.instance.client
          .from('cane_data')
          .select()
          .eq('user_id', userId)
          .order('updated_at', ascending: false)
          .limit(1)
          .maybeSingle();

      if (response != null) {
        onUpdate(response);
      }
    } catch (error) {
      // Ignore transient fetch failures and keep polling.
    }
  }

  void stopPolling() {
    _timer?.cancel();
    _timer = null;
  }
}
