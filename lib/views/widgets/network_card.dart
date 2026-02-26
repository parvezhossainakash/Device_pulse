import 'package:flutter/material.dart';

class NetworkCard extends StatelessWidget {
  final String wifiSsid;
  final int wifiRssi;
  final String localIp;
  final String carrierName;
  final int signalStrengthDbm;
  final String simState;

  const NetworkCard({
    super.key,
    required this.wifiSsid,
    required this.wifiRssi,
    required this.localIp,
    required this.carrierName,
    required this.signalStrengthDbm,
    required this.simState,
  });

  IconData _wifiIcon() {
    if (wifiRssi > -50) return Icons.wifi;
    if (wifiRssi > -70) return Icons.wifi_2_bar;
    return Icons.wifi_1_bar;
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.network_check, color: Colors.blue),
                const SizedBox(width: 8),
                Text(
                  'Network',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Wi-Fi section
            Row(
              children: [
                Icon(_wifiIcon(), size: 18, color: Colors.blue),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('Wi-Fi: $wifiSsid'),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.only(left: 26),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('RSSI: $wifiRssi dBm',
                      style: Theme.of(context).textTheme.bodySmall),
                  Text('IP: $localIp',
                      style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            const Divider(height: 16),
            // Cellular section
            Row(
              children: [
                const Icon(Icons.cell_tower, size: 18, color: Colors.orange),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('Carrier: $carrierName'),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.only(left: 26),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Signal: ${signalStrengthDbm == -999 ? "N/A" : "$signalStrengthDbm dBm"}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  Text('SIM: $simState',
                      style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
