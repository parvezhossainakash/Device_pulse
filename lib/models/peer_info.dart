class PeerInfo {
  final String name;
  final String host;
  final int port;

  const PeerInfo({
    required this.name,
    required this.host,
    required this.port,
  });

  factory PeerInfo.fromJson(Map<String, dynamic> json) {
    return PeerInfo(
      name: json['name'] as String,
      host: json['host'] as String,
      port: json['port'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'host': host,
      'port': port,
    };
  }
}
