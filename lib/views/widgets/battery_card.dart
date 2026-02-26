import 'package:flutter/material.dart';

class BatteryCard extends StatelessWidget {
  final double temperature;
  final String health;
  final int level;

  const BatteryCard({
    super.key,
    required this.temperature,
    required this.health,
    required this.level,
  });

  Color _levelColor() {
    if (level > 50) return Colors.green;
    if (level > 20) return Colors.orange;
    return Colors.red;
  }

  IconData _healthIcon() {
    switch (health) {
      case 'Good':
        return Icons.check_circle;
      case 'Overheat':
        return Icons.whatshot;
      case 'Cold':
        return Icons.ac_unit;
      default:
        return Icons.warning;
    }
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
                Icon(Icons.battery_full, color: _levelColor()),
                const SizedBox(width: 8),
                Text(
                  'Battery',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Level: $level%'),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: level / 100.0,
                          backgroundColor: Colors.grey[300],
                          valueColor:
                              AlwaysStoppedAnimation<Color>(_levelColor()),
                          minHeight: 8,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.thermostat,
                        size: 18,
                        color: temperature > 40 ? Colors.red : Colors.grey),
                    const SizedBox(width: 4),
                    Text(
                      '${temperature.toStringAsFixed(1)} °C',
                      style: TextStyle(
                        color: temperature > 40 ? Colors.red : null,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Icon(_healthIcon(),
                        size: 18,
                        color: health == 'Good' ? Colors.green : Colors.orange),
                    const SizedBox(width: 4),
                    Text(health),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
