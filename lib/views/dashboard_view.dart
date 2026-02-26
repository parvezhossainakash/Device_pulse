import 'package:flutter/material.dart';
import '../controller/dashboard_controller.dart';
import '../controller/received_data_controller.dart';
import '../controller/sharing_controller.dart';
import '../models/peer_info.dart';
import 'widgets/battery_card.dart';
import 'widgets/network_card.dart';
import 'widgets/activity_card.dart';
import 'widgets/device_info_card.dart';
import 'widgets/peer_tile.dart';

class DashboardView extends StatefulWidget {
  final DashboardController dashboardController;
  final SharingController sharingController;
  final ReceivedDataController receivedDataController;

  const DashboardView({
    super.key,
    required this.dashboardController,
    required this.sharingController,
    required this.receivedDataController,
  });

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  @override
  void initState() {
    super.initState();
    widget.dashboardController.addListener(_onUpdate);
    widget.sharingController.addListener(_onUpdate);
    _init();
  }

  Future<void> _init() async {
    await widget.dashboardController.requestPermissions();
    widget.dashboardController.startPolling();
  }

  void _onUpdate() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.dashboardController.removeListener(_onUpdate);
    widget.sharingController.removeListener(_onUpdate);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.dashboardController.currentData;
    final error = widget.dashboardController.error;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Device Pulse'),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'Received Data',
            onPressed: () => Navigator.pushNamed(context, '/received'),
          ),
        ],
      ),
      body: _buildBody(data, error),
    );
  }

  Widget _buildBody(data, String? error) {
    if (error != null && data == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 16),
              Text('Error: $error', textAlign: TextAlign.center),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => widget.dashboardController.startPolling(),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (data == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        BatteryCard(
          temperature: data.batteryTemperature,
          health: data.batteryHealth,
          level: data.batteryLevel,
        ),
        const SizedBox(height: 8),
        NetworkCard(
          wifiSsid: data.wifiSsid,
          wifiRssi: data.wifiRssi,
          localIp: data.localIp,
          carrierName: data.carrierName,
          signalStrengthDbm: data.signalStrengthDbm,
          simState: data.simState,
        ),
        const SizedBox(height: 8),
        ActivityCard(
          stepCount: data.stepCount,
          detectedActivity: data.detectedActivity,
        ),
        const SizedBox(height: 8),
        DeviceInfoCard(
          model: data.deviceModel,
          androidVersion: data.androidVersion,
          deviceName: data.deviceName,
        ),
        const SizedBox(height: 16),
        _buildSharingSection(),
        if (widget.sharingController.peers.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              'Nearby Devices (${widget.sharingController.peers.length})',
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
          ...widget.sharingController.peers.map(
            (peer) => PeerTile(
              peer: peer,
              onSend: () => _sendToPeer(peer),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSharingSection() {
    final sc = widget.sharingController;
    return Card(
      color: sc.isSharing
          ? Theme.of(context).colorScheme.primaryContainer
          : null,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            FilledButton.icon(
              icon: Icon(sc.isSharing ? Icons.stop : Icons.share),
              label: Text(sc.isSharing ? 'Stop Sharing' : 'Share My Pulse'),
              onPressed: () {
                if (sc.isSharing) {
                  sc.stopSharing();
                } else {
                  final deviceName =
                      widget.dashboardController.currentData?.deviceName ??
                          'Unknown';
                  sc.startSharing(deviceName);
                }
              },
            ),
            if (sc.isSharing && sc.peers.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'Searching for nearby devices...',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            if (sc.error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  sc.error!,
                  style: const TextStyle(color: Colors.red, fontSize: 12),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _sendToPeer(PeerInfo peer) async {
    final data = widget.dashboardController.currentData;
    if (data != null) {
      await widget.sharingController.sendToPeer(peer, data);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Sent to ${peer.name}')),
        );
      }
    }
  }
}
