import 'package:hive_flutter/hive_flutter.dart';

class StorageService {
  static const _boxName = 'received_snapshots';
  static late Box<Map> _box;

  static Future<void> init() async {
    await Hive.initFlutter();
    _box = await Hive.openBox<Map>(_boxName);
  }

  static Future<void> saveSnapshot(Map<String, dynamic> data) async {
    await _box.put(data['timestamp'], data);
  }

  static List<Map<String, dynamic>> getAllSnapshots() {
    return _box.values
        .map((m) => Map<String, dynamic>.from(m))
        .toList()
      ..sort((a, b) =>
          (b['timestamp'] as String).compareTo(a['timestamp'] as String));
  }

  static Future<void> deleteSnapshot(String timestamp) async {
    await _box.delete(timestamp);
  }

  static Future<void> clearAll() async {
    await _box.clear();
  }
}
