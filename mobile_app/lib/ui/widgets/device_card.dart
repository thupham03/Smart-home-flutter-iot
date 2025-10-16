import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'controlbottomsheet.dart';
import 'package:smart_home_app/ui/services/http_timer.dart';
import 'package:smart_home_app/ui/services/mqtt_button_control.dart';

class DeviceCard extends StatefulWidget {
  final IconData icon;
  final String title;
  final int quantity;
  final bool status;
  final ValueChanged<bool> onToggle;
  final String mqttStatusTopic;

  const DeviceCard({
    Key? key,
    required this.icon,
    required this.title,
    required this.quantity,
    required this.status,
    required this.onToggle,
    required this.mqttStatusTopic,
  }) : super(key: key);

  @override
  _DeviceCardState createState() => _DeviceCardState();
}

class _DeviceCardState extends State<DeviceCard> {
  late bool _currentStatus;
  String _currentMode = 'Thủ công';
  TimeOfDay? _scheduleTime;
  late MqttButtonControl mqttControl;

  @override
  void initState() {
    super.initState();
    _currentStatus = widget.status;
    _loadStatus();
    mqttControl = MqttButtonControl();
    mqttControl.connect().then((_) {
      mqttControl.subscribe(widget.mqttStatusTopic, _onMqttMessage);
    });
  }

  Future<void> _loadStatus() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    setState(() {
      _currentStatus = prefs.getBool(widget.title) ?? widget.status;
      _currentMode = prefs.getString('${widget.title}_mode') ?? 'Thủ công';
      final hour = prefs.getInt('${widget.title}_schedule_hour');
      final minute = prefs.getInt('${widget.title}_schedule_minute');
      if (hour != null && minute != null) {
        _scheduleTime = TimeOfDay(hour: hour, minute: minute);
      }
    });
  }

  Future<void> _saveStatus(bool status) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool(widget.title, status);
    await prefs.setString('${widget.title}_mode', _currentMode);
    if (_scheduleTime != null) {
      await prefs.setInt('${widget.title}_schedule_hour', _scheduleTime!.hour);
      await prefs.setInt(
          '${widget.title}_schedule_minute', _scheduleTime!.minute);
    }
  }

  void _showBottomSheet() async {
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => ControlBottomSheet(
        title: widget.title,
        isFan: widget.title == 'Quạt',
        currentMode: _currentMode,
        currentStatus: _currentStatus,
      ),
    );

    if (result != null) {
      setState(() {
        _currentMode = result['mode'];
        _currentStatus = result['status'];
        if (_currentMode == "Hẹn giờ") {
          _scheduleTime = result['scheduleTime'];
          if (_scheduleTime != null) {
            String deviceId =
                widget.title == 'Quạt' ? 'fan_timer' : 'led_timer';
            sendScheduleTime(
                _scheduleTime!.hour, _scheduleTime!.minute, deviceId);
          }
        }
      });
      _saveStatus(_currentStatus);
      widget.onToggle(_currentStatus);
    }
  }

  void _onMqttMessage(String message) {
    setState(() {
      _currentStatus = message == '1';
    });
  }

  @override
  void dispose() {
    mqttControl.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _showBottomSheet,
      child: Container(
        width: (MediaQuery.of(context).size.width / 2) - 16,
        padding: const EdgeInsets.all(16.0),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF7FF),
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [
            BoxShadow(
              color: Color(0x1A000000),
              offset: Offset(0, 2),
              blurRadius: 10,
              spreadRadius: 0,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(widget.icon, size: 50, color: Colors.black),
            const SizedBox(height: 10),
            Text(
              widget.title,
              style: const TextStyle(fontSize: 18, color: Colors.black),
            ),
            const SizedBox(height: 10),
            if (_currentMode == "Thủ công")
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "Điều khiển",
                    style: TextStyle(fontSize: 16, color: Colors.black),
                  ),
                  Switch(
                    value: _currentStatus,
                    onChanged: (bool value) {
                      setState(() {
                        _currentStatus = value;
                      });
                      _saveStatus(value);
                      widget.onToggle(value);
                    },
                    activeColor: Colors.green,
                  ),
                ],
              )
            else if (_currentMode == "Hẹn giờ" && _scheduleTime != null)
              Text(
                "Hẹn giờ: ${_scheduleTime!.format(context)}",
                style: const TextStyle(fontSize: 16, color: Colors.green),
              ),
          ],
        ),
      ),
    );
  }
}
