
import 'package:flutter/material.dart';


import 'controller/dashboard_controller.dart';
import 'controller/received_data_controller.dart';
import 'controller/sharing_controller.dart';
import 'views/dashboard_view.dart';
import 'views/received_data_view.dart';

class DevicePulseApp extends StatefulWidget {
   DevicePulseApp({super.key});

  @override
  State<DevicePulseApp> createState() => _DevicePulseAppState();
}


class _DevicePulseAppState extends State<DevicePulseApp> {
  late final DashboardController _dashboardController;
  late final SharingController _sharingController;
  late final ReceivedDataController _receivedDataController;

  @override
  void initState() {
    super.initState();
    _dashboardController = DashboardController();
    _sharingController = SharingController();
    _receivedDataController = ReceivedDataController();

    _sharingController.onDataReceived = (data) {
      _receivedDataController.saveSnapshot(data);
    };
  }

  @override
  void dispose() {
    _dashboardController.dispose();
    _sharingController.dispose();
    _receivedDataController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Device Pulse',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: DashboardView(
        dashboardController: _dashboardController,
        sharingController: _sharingController,
        receivedDataController: _receivedDataController,
      ),
      routes: {
        '/received': (_) =>
            ReceivedDataView(controller: _receivedDataController),
      },
    );
  }
}
