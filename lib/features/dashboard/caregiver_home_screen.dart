import 'package:flutter/material.dart';

import '../../core/models/cane_data_model.dart';
import '../../core/services/location_poller.dart';

class CaregiverHomeScreen extends StatefulWidget {
  final String userId;

  const CaregiverHomeScreen({super.key, required this.userId});

  @override
  State<CaregiverHomeScreen> createState() => _CaregiverHomeScreenState();
}

class _CaregiverHomeScreenState extends State<CaregiverHomeScreen> {
  late final LocationPoller _poller;
  CaneData? _caneData;

  @override
  void initState() {
    super.initState();
    _poller = LocationPoller(widget.userId);
    _poller.startPolling((data) {
      if (!mounted) return;
      setState(() {
        _caneData = CaneData.fromJson(data);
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
    final caneData = _caneData;

    if (caneData == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Lat: ${caneData.latitude}, Lng: ${caneData.longitude}'),
        Text('Fall detected: ${caneData.fallDetected}'),
        const SizedBox(height: 12),
        Text('Battery: ${caneData.battery}%'),
        Text('Steps: ${caneData.steps}'),
        Text('SOS: ${caneData.sosActive}'),
      ],
    );
  }
}
