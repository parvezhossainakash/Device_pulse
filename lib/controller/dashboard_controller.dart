import 'dart:async';

import 'package:flutter/material.dart';

import '../models/device_data.dart';
import '../services/native_bridge.dart';

class DashboardController extends ChangeNotifier {
  DeviceData? _currentData;
  Timer? _pollTimer;
  String? _error;
  bool _permissionsGranted = false;

  DeviceData? get currentData => _currentData;
  String? get error => _error;
  bool get permissionsGranted => _permissionsGranted;

  Future<void> requestPermissions() async {
    try {
      _permissionsGranted = await NativeBridge.requestPermissions();
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  void startPolling({Duration interval = const Duration(seconds: 2)}) {
    _pollTimer?.cancel();
    _collectData();
    _pollTimer = Timer.periodic(interval, (_) => _collectData());
  }

  Future<void> _collectData() async {
    try {
      final results = await Future.wait([
        NativeBridge.getBatteryInfo(),
        NativeBridge.getStepCount(),
        NativeBridge.getActivity(),
        NativeBridge.getWifiInfo(),
        NativeBridge.getCellularInfo(),
        NativeBridge.getDeviceInfo(),
      ]);

      final battery = results[0];
      final steps = results[1];
      final activity = results[2];
      final wifi = results[3];
      final cellular = results[4];
      final device = results[5];

      _currentData = DeviceData(
        batteryTemperature: (battery['temperature'] as num).toDouble(),
        batteryHealth: battery['health'] as String,
        batteryLevel: battery['level'] as int,
        stepCount: steps['stepCount'] as int,
        detectedActivity: activity['activity'] as String,
        wifiSsid: wifi['ssid'] as String,
        wifiRssi: wifi['rssi'] as int,
        localIp: wifi['localIp'] as String,
        carrierName: cellular['carrier'] as String,
        signalStrengthDbm: cellular['signalStrengthDbm'] as int,
        simState: cellular['simState'] as String,
        deviceModel: device['model'] as String,
        androidVersion: device['androidVersion'] as String,
        deviceName: device['deviceName'] as String,
        timestamp: DateTime.now().toIso8601String(),
        senderDeviceName: device['deviceName'] as String,
      );
      _error = null;
    } catch (e) {
      _error = e.toString();
    }
    notifyListeners();
  }

  void stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  @override
  void dispose() {
    stopPolling();
    super.dispose();
  }
}
