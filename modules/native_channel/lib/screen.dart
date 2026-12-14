import 'package:flutter/material.dart';

import 'device_info_channel.dart';

/// The screen the demo runs: one button, one typed answer.
class NativeChannelScreen extends StatefulWidget {
  const NativeChannelScreen({required this.channel, super.key});

  final DeviceInfoChannel channel;

  @override
  State<NativeChannelScreen> createState() => _NativeChannelScreenState();
}

class _NativeChannelScreenState extends State<NativeChannelScreen> {
  String _battery = 'not read yet';
  String _thermal = 'not read yet';

  Future<void> _read() async {
    final reading = await widget.channel.batteryLevel();
    final thermal = await widget.channel.thermalState();
    if (!mounted) {
      return;
    }
    setState(() {
      _battery = reading.toString();
      _thermal = thermal.name;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Device info')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Text('Battery: $_battery'),
          Text('Thermal: $_thermal'),
          const SizedBox(height: 16),
          FilledButton(onPressed: _read, child: const Text('Read the device')),
        ],
      ),
    );
  }
}
