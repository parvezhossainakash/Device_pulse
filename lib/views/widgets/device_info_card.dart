import 'package:flutter/material.dart';

class DeviceInfoCard extends StatelessWidget {
  final String model;
  final String androidVersion;
  final String deviceName;

  const DeviceInfoCard({
    super.key,
    required this.model,
    required this.androidVersion,
    required this.deviceName,
  });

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
                const Icon(Icons.phone_android, color: Colors.indigo),
                const SizedBox(width: 8),
                Text(
                  'Device',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 12),
            _infoRow(Icons.smartphone, 'Model', model),
            const SizedBox(height: 4),
            _infoRow(Icons.android, 'Android', androidVersion),
            const SizedBox(height: 4),
            _infoRow(Icons.label, 'Name', deviceName),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey),
        const SizedBox(width: 8),
        Text('$label: '),
        Expanded(
          child: Text(
            value,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
  }
}
