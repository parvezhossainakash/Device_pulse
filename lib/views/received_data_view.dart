import 'package:flutter/material.dart';

import '../controller/received_data_controller.dart';
import '../models/device_data.dart';

class ReceivedDataView extends StatefulWidget {
  final ReceivedDataController controller;

  const ReceivedDataView({super.key, required this.controller});

  @override
  State<ReceivedDataView> createState() => _ReceivedDataViewState();
}

class _ReceivedDataViewState extends State<ReceivedDataView> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onUpdate);
    widget.controller.loadAll();
  }

  void _onUpdate() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onUpdate);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final snapshots = widget.controller.snapshots;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Received Snapshots'),
        actions: [
          if (snapshots.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep),
              tooltip: 'Clear all',
              onPressed: () => _confirmClear(),
            ),
        ],
      ),
      body: snapshots.isEmpty
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.inbox, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'No received snapshots yet',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            )
          : ListView.builder(
              itemCount: snapshots.length,
              padding: const EdgeInsets.all(8),
              itemBuilder: (context, index) =>
                  _buildSnapshotTile(snapshots[index]),
            ),
    );
  }

  Widget _buildSnapshotTile(DeviceData s) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ExpansionTile(
        leading: const CircleAvatar(child: Icon(Icons.devices)),
        title: Text(s.senderDeviceName),
        subtitle: Text(
          _formatTimestamp(s.timestamp),
          style: Theme.of(context).textTheme.bodySmall,
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline, size: 20),
          onPressed: () => widget.controller.deleteSnapshot(s),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              children: [
                _row('Battery', '${s.batteryLevel}% | ${s.batteryHealth} | ${s.batteryTemperature.toStringAsFixed(1)}°C'),
                _row('Activity', '${s.stepCount} steps | ${s.detectedActivity}'),
                _row('Wi-Fi', '${s.wifiSsid} (${s.wifiRssi} dBm)'),
                _row('IP', s.localIp),
                _row('Carrier', '${s.carrierName} | ${s.signalStrengthDbm == -999 ? "N/A" : "${s.signalStrengthDbm} dBm"}'),
                _row('SIM', s.simState),
                _row('Device', '${s.deviceModel} | Android ${s.androidVersion}'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 70,
            child: Text(
              label,
              style: const TextStyle(
                  fontWeight: FontWeight.w600, fontSize: 12, color: Colors.grey),
            ),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }

  String _formatTimestamp(String iso) {
    try {
      final dt = DateTime.parse(iso);
      return '${dt.day}/${dt.month}/${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}:${dt.second.toString().padLeft(2, '0')}';
    } catch (_) {
      return iso;
    }
  }

  void _confirmClear() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear All'),
        content: const Text('Delete all received snapshots?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              widget.controller.clearAll();
              Navigator.pop(ctx);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
