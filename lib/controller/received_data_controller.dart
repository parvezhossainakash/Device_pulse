import 'package:flutter/foundation.dart';
import '../models/device_data.dart';
import '../services/storage_service.dart';

class ReceivedDataController extends ChangeNotifier {
  List<DeviceData> _snapshots = [];

  List<DeviceData> get snapshots => List.unmodifiable(_snapshots);

  void loadAll() {
    _snapshots = StorageService.getAllSnapshots()
        .map((m) => DeviceData.fromJson(m))
        .toList();
    notifyListeners();
  }

  Future<void> saveSnapshot(DeviceData data) async {
    await StorageService.saveSnapshot(data.toJson());
    loadAll();
  }

  Future<void> deleteSnapshot(DeviceData data) async {
    await StorageService.deleteSnapshot(data.timestamp);
    loadAll();
  }

  Future<void> clearAll() async {
    await StorageService.clearAll();
    _snapshots.clear();
    notifyListeners();
  }
}
