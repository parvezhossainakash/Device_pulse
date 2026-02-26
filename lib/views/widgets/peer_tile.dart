import 'package:flutter/material.dart';
import '../../models/peer_info.dart';

class PeerTile extends StatelessWidget {
  final PeerInfo peer;
  final VoidCallback onSend;

  const PeerTile({
    super.key,
    required this.peer,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const CircleAvatar(
        child: Icon(Icons.devices),
      ),
      title: Text(peer.name),
      subtitle: Text('${peer.host}:${peer.port}'),
      trailing: IconButton(
        icon: const Icon(Icons.send, color: Colors.teal),
        onPressed: onSend,
        tooltip: 'Send data',
      ),
    );
  }
}
