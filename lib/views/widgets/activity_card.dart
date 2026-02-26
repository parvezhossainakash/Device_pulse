import 'package:flutter/material.dart';

class ActivityCard extends StatelessWidget {
  final int stepCount;
  final String detectedActivity;

  const ActivityCard({
    super.key,
    required this.stepCount,
    required this.detectedActivity,
  });

  IconData _activityIcon() {
    switch (detectedActivity) {
      case 'Walking':
        return Icons.directions_walk;
      case 'Running':
        return Icons.directions_run;
      case 'Still':
        return Icons.airline_seat_recline_normal;
      default:
        return Icons.help_outline;
    }
  }

  Color _activityColor() {
    switch (detectedActivity) {
      case 'Walking':
        return Colors.green;
      case 'Running':
        return Colors.orange;
      case 'Still':
        return Colors.blue;
      default:
        return Colors.grey;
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
                const Icon(Icons.fitness_center, color: Colors.purple),
                const SizedBox(width: 8),
                Text(
                  'Activity',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.directions_walk,
                        size: 18, color: Colors.teal),
                    const SizedBox(width: 8),
                    Text('Steps: $stepCount'),
                  ],
                ),
                Chip(
                  avatar: Icon(_activityIcon(),
                      size: 18, color: _activityColor()),
                  label: Text(detectedActivity),
                  backgroundColor: _activityColor().withValues(alpha: 0.1),
                  side: BorderSide(color: _activityColor().withValues(alpha: 0.3)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
