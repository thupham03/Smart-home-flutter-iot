import 'package:flutter/material.dart';

class CustomNotification extends StatelessWidget {
  final String feed;
  final String message;

  const CustomNotification(
      {required this.feed, required this.message, Key? key})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    String title = '';
    String description = '';

    if (feed == 'temperature' && double.tryParse(message) != null) {
      double temperature = double.parse(message);
      if (temperature > 35) {
        title = 'Nhiệt độ quá cao';
        description = 'Nhiệt độ hiện tại: $temperature°C';
      }
    } else if (feed == 'humidity' && double.tryParse(message) != null) {
      double humidity = double.parse(message);
      if (humidity > 100) {
        title = 'Độ ẩm quá cao';
        description = 'Độ ẩm hiện tại: $humidity%';
      }
    } else if (feed == 'distance' && double.tryParse(message) != null) {
      double distance = double.parse(message);
      if (distance < 50) {
        title = 'Khoảng cách quá gần';
        description = 'Khoảng cách hiện tại: $distance cm';
      }
    } else if (feed == 'flameStatus' && message == '1') {
      title = 'Phát hiện lửa';
      description = 'Có lửa được phát hiện!';
    }

    if (title.isEmpty) {
      return SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFFEF7FF),
          borderRadius: BorderRadius.circular(30),
          boxShadow: const [
            BoxShadow(
              color: Color(0x1A000000),
              offset: Offset(0, 2),
              blurRadius: 10,
              spreadRadius: 0,
            ),
          ],
        ),
        child: Container(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 18, color: Colors.black),
              ),
              const SizedBox(height: 8),
              Text(
                description,
                style: const TextStyle(fontSize: 16, color: Color(0xFF848484)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
