import 'package:flutter/material.dart';
import 'package:smart_home_app/ui/widgets/status_device.dart';
import 'package:smart_home_app/ui/widgets/device_card.dart';
import 'package:smart_home_app/ui/widgets/user_header.dart';
import 'package:smart_home_app/ui/widgets/chat_bot.dart';
import 'package:smart_home_app/ui/services/mqtt_button_control.dart';

class Homepage extends StatefulWidget {
  const Homepage({super.key});

  @override
  _HomepageState createState() => _HomepageState();
}

class _HomepageState extends State<Homepage> {
  final MqttButtonControl mqttControl = MqttButtonControl();

  List<Map<String, dynamic>> _devices = [
    {
      'icon': Icons.air,
      'title': 'Quạt',
      'status': false,
      'mqtt_command': 'fan',
      'mqtt_status_topic': 'thup/feeds/fanStatus'
    },
    {
      'icon': Icons.light,
      'title': 'Đèn',
      'status': false,
      'mqtt_command': 'led',
      'mqtt_status_topic': 'thup/feeds/ledstatus'
    }
  ];

  @override
  void initState() {
    super.initState();
    mqttControl.connect();
  }

  void _handleDeviceToggle(String command, bool status) {
    final voiceCommand = status ? '${command}_on' : '${command}_off';
    mqttControl.sendVoiceCommand(voiceCommand);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const UserHeader(),
          const SizedBox(height: 20),
          const StatusDevice(),
          const SizedBox(height: 20),
          Expanded(
            child: SingleChildScrollView(
              child: Wrap(
                spacing: 8.0,
                runSpacing: 8.0,
                children: _devices.map((device) {
                  return DeviceCard(
                    icon: device['icon'],
                    title: device['title'],
                    status: device['status'],
                    quantity: 1,
                    onToggle: (newStatus) {
                      _handleDeviceToggle(device['mqtt_command'], newStatus);
                    },
                    mqttStatusTopic: device['mqtt_status_topic'],
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => ChatBot()),
          );
        },
        backgroundColor: Colors.blue,
        child: const Icon(
          Icons.chat,
          color: Colors.white,
        ),
      ),
    );
  }

  @override
  void dispose() {
    mqttControl.disconnect();
    super.dispose();
  }
}
