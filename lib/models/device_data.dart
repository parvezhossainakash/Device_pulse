class DeviceData {
  final double batteryTemperature;
  final String batteryHealth;
  final int batteryLevel;
  final int stepCount;
  final String detectedActivity;
  final String wifiSsid;
  final int wifiRssi;
  final String localIp;
  final String carrierName;
  final int signalStrengthDbm;
  final String simState;
  final String deviceModel;
  final String androidVersion;
  final String deviceName;
  final String timestamp;
  final String senderDeviceName;

  const DeviceData({
    required this.batteryTemperature,
    required this.batteryHealth,
    required this.batteryLevel,
    required this.stepCount,
    required this.detectedActivity,
    required this.wifiSsid,
    required this.wifiRssi,
    required this.localIp,
    required this.carrierName,
    required this.signalStrengthDbm,
    required this.simState,
    required this.deviceModel,
    required this.androidVersion,
    required this.deviceName,
    required this.timestamp,
    required this.senderDeviceName,
  });

  factory DeviceData.fromJson(Map<String, dynamic> json) {
    return DeviceData(
      batteryTemperature: (json['batteryTemperature'] as num).toDouble(),
      batteryHealth: json['batteryHealth'] as String,
      batteryLevel: json['batteryLevel'] as int,
      stepCount: json['stepCount'] as int,
      detectedActivity: json['detectedActivity'] as String,
      wifiSsid: json['wifiSsid'] as String,
      wifiRssi: json['wifiRssi'] as int,
      localIp: json['localIp'] as String,
      carrierName: json['carrierName'] as String,
      signalStrengthDbm: json['signalStrengthDbm'] as int,
      simState: json['simState'] as String,
      deviceModel: json['deviceModel'] as String,
      androidVersion: json['androidVersion'] as String,
      deviceName: json['deviceName'] as String,
      timestamp: json['timestamp'] as String,
      senderDeviceName: json['senderDeviceName'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'batteryTemperature': batteryTemperature,
      'batteryHealth': batteryHealth,
      'batteryLevel': batteryLevel,
      'stepCount': stepCount,
      'detectedActivity': detectedActivity,
      'wifiSsid': wifiSsid,
      'wifiRssi': wifiRssi,
      'localIp': localIp,
      'carrierName': carrierName,
      'signalStrengthDbm': signalStrengthDbm,
      'simState': simState,
      'deviceModel': deviceModel,
      'androidVersion': androidVersion,
      'deviceName': deviceName,
      'timestamp': timestamp,
      'senderDeviceName': senderDeviceName,
    };
  }
}
