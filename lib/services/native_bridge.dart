import 'package:flutter/services.dart';

class NativeBridge {
  static const _channel = MethodChannel('com.example.battery_health/channel');
  static const _eventChannel =
      EventChannel('com.example.battery_health/events');

  // Data collection

  static Future<Map<String, dynamic>> getBatteryInfo() async {
    final result = await _channel.invokeMethod('getBatteryInfo');
    return Map<String, dynamic>.from(result as Map);
  }

  static Future<Map<String, dynamic>> getStepCount() async {
    final result = await _channel.invokeMethod('getStepCount');
    return Map<String, dynamic>.from(result as Map);
  }

  static Future<Map<String, dynamic>> getActivity() async {
    final result = await _channel.invokeMethod('getActivity');
    return Map<String, dynamic>.from(result as Map);
  }

  static Future<Map<String, dynamic>> getWifiInfo() async {
    final result = await _channel.invokeMethod('getWifiInfo');
    return Map<String, dynamic>.from(result as Map);
  }

  static Future<Map<String, dynamic>> getCellularInfo() async {
    final result = await _channel.invokeMethod('getCellularInfo');
    return Map<String, dynamic>.from(result as Map);
  }

  static Future<Map<String, dynamic>> getDeviceInfo() async {
    final result = await _channel.invokeMethod('getDeviceInfo');
    return Map<String, dynamic>.from(result as Map);
  }

  // Permissions

  static Future<bool> requestPermissions() async {
    final result = await _channel.invokeMethod('requestPermissions');
    return result as bool;
  }

  // Discovery

  static Future<void> startDiscovery() async {
    await _channel.invokeMethod('startDiscovery');
  }

  static Future<void> stopDiscovery() async {
    await _channel.invokeMethod('stopDiscovery');
  }

  // Sharing

  static Future<int> startServer() async {
    final port = await _channel.invokeMethod('startServer');
    return port as int;
  }

  static Future<void> sendData(String host, int port, String jsonData) async {
    await _channel.invokeMethod('sendData', {
      'host': host,
      'port': port,
      'data': jsonData,
    });
  }

  static Future<void> registerService(String name, int port) async {
    await _channel.invokeMethod('registerService', {
      'name': name,
      'port': port,
    });
  }

  static Future<void> unregisterService() async {
    await _channel.invokeMethod('unregisterService');
  }

  // Event stream for peer discovery and data reception
  static Stream<dynamic> get events => _eventChannel.receiveBroadcastStream();
}
