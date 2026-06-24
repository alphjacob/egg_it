import 'package:flutter/material.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        children: const [

          ListTile(
            leading: Icon(Icons.volume_up),
            title: Text('Alarm Sound'),
            trailing: Text('ON'),
          ),

          Divider(),

          ListTile(
            leading: Icon(Icons.vibration),
            title: Text('Vibration'),
            trailing: Text('ON'),
          ),

          Divider(),

          ListTile(
            leading: Icon(Icons.screen_lock_portrait),
            title: Text('Splash Screen'),
            trailing: Text('ON'),
          ),
        ],
      ),
    );
  }
}