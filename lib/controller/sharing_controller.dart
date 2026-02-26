import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';

import '../models/peer_info.dart';
import '../models/device_data.dart';
import '../services/native_bridge.dart';

class SharingController extends ChangeNotifier {
  final List<PeerInfo> _peers = [];
  bool _isSharing = false;
  StreamSubscription? _eventSubscription;
  String? _error;

  void Function(DeviceData)? onDataReceived;

  List<PeerInfo> get peers => List.unmodifiable(_peers);
  bool get isSharing => _isSharing;
  String? get error => _error;

  Future<void> startSharing(String deviceName) async {
    try {
      final port = await NativeBridge.startServer();
      await NativeBridge.registerService(deviceName, port);
      await NativeBridge.startDiscovery();

      _isSharing = true;
      _eventSubscription = NativeBridge.events.listen(_handleEvent);

      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  void _handleEvent(dynamic event) {
    final map = Map<String, dynamic>.from(event as Map);
    switch (map['type']) {
      case 'peerDiscovered':
        final peer = PeerInfo(
          name: map['name'] as String,
          host: map['host'] as String,
          port: map['port'] as int,
        );
        if (!_peers.any((p) => p.host == peer.host && p.port == peer.port)) {
          _peers.add(peer);
          notifyListeners();
        }
        break;
      case 'peerLost':
        _peers.removeWhere((p) => p.name == map['name']);
        notifyListeners();
        break;
      case 'dataReceived':
        final jsonStr = map['data'] as String;
        try {
          final dataMap = json.decode(jsonStr) as Map<String, dynamic>;
          final deviceData = DeviceData.fromJson(dataMap);
          onDataReceived?.call(deviceData);
        } catch (_) {}
        break;
    }
  }

  Future<void> sendToPeer(PeerInfo peer, DeviceData data) async {
    try {
      await NativeBridge.sendData(
        peer.host,
        peer.port,
        json.encode(data.toJson()),
      );
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<void> stopSharing() async {
    try {
      await _eventSubscription?.cancel();
      _eventSubscription = null;
      await NativeBridge.stopDiscovery();
      await NativeBridge.unregisterService();
    } catch (_) {}
    _peers.clear();
    _isSharing = false;
    notifyListeners();
  }

  @override
  void dispose() {
    stopSharing();
    super.dispose();
  }
}
