import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  static const MethodChannel _channel = MethodChannel('shieldiq/native');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.notifications),
            title: const Text("Notification Access"),
            onTap: () => _channel.invokeMethod("openNotificationAccess"),
          ),
          ListTile(
            leading: const Icon(Icons.security),
            title: const Text("Usage Access"),
            onTap: () => _channel.invokeMethod("openUsageAccess"),
          ),
        ],
      ),
    );
  }
}