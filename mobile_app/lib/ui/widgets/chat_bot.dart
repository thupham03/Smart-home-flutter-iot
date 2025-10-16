import 'package:flutter/material.dart';
import 'package:smart_home_app/models/chat_message.dart';
import 'package:smart_home_app/ui/services/gemini_services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'dart:async';

class ChatBot extends StatefulWidget {
  @override
  _ChatBotState createState() => _ChatBotState();
}

class _ChatBotState extends State<ChatBot> {
  final TextEditingController _textController = TextEditingController();
  final List<ChatMessage> _messages = [];
  final GeminiService _geminiService = GeminiService();
  bool _isLoading = false;
  final String serverUrl =
      'https://521d-2001-ee0-1b2a-371f-1ce2-43ac-cd2c-24b2.ngrok-free.app';

  double _temperatureThreshold = 35.0;
  Timer? _temperatureCheckTimer;
  bool _hasWarnedTemperature = false;

  @override
  void initState() {
    super.initState();
    initializeDateFormatting('vi_VN', null);
    _addSystemMessage();
  }

  void _addSystemMessage() {
    setState(() {
      _messages.add(ChatMessage(
        content: 'Xin chào! Tôi có thể giúp gì cho bạn?\n\n'
            'Bạn có thể:\n'
            '- Điều khiển đèn (bật/tắt)\n'
            '- Điều khiển quạt (bật/tắt)\n'
            '- Điều khiển cửa (mở/đóng)\n'
            '- Điều khiển còi (bật/tắt)\n'
            '- Kiểm tra trạng thái thiết bị\n'
            '- Xem nhiệt độ hiện tại\n'
            '- Xem độ ẩm hiện tại\n'
            '- Xem khoảng cách\n'
            '- Xem trạng thái cảm biến lửa\n'
            '- Xem thống kê cảm biến\n'
            '- Hỏi ngày giờ hiện tại\n'
            '- Hoặc bất kỳ câu hỏi nào khác',
        isUser: false,
        timestamp: DateTime.now(),
      ));
    });
  }

  Future<Map<String, dynamic>> getSensorData() async {
    try {
      final response = await http.get(Uri.parse('$serverUrl/sensor-data'));
      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
      throw Exception('Failed to get sensor data');
    } catch (e) {
      print('Error getting sensor data: $e');
      throw e;
    }
  }

  bool isDateQuery(String text) {
    final lowercaseText = text.toLowerCase().trim();
    return lowercaseText.contains('ngày') ||
        lowercaseText.contains('date') ||
        lowercaseText.contains('ngay may') ||
        lowercaseText.contains('ngày tháng') ||
        lowercaseText.contains('ngày mấy');
  }

  bool isTimeQuery(String text) {
    final lowercaseText = text.toLowerCase().trim();
    return lowercaseText.contains('mấy giờ') ||
        lowercaseText.contains('giờ') ||
        lowercaseText.contains('may gio') ||
        lowercaseText.contains('thời gian');
  }

  bool isDayOfWeekQuery(String text) {
    final lowercaseText = text.toLowerCase().trim();
    return lowercaseText.contains('thứ mấy') ||
        lowercaseText.contains('thứ') ||
        lowercaseText.contains('thu may');
  }

  String getDayOfWeek() {
    final now = DateTime.now().toLocal();
    final weekday = now.weekday;
    String dayName;
    switch (weekday) {
      case 1:
        dayName = 'thứ Hai';
        break;
      case 2:
        dayName = 'thứ Ba';
        break;
      case 3:
        dayName = 'thứ Tư';
        break;
      case 4:
        dayName = 'thứ Năm';
        break;
      case 5:
        dayName = 'thứ Sáu';
        break;
      case 6:
        dayName = 'thứ Bảy';
        break;
      case 7:
        dayName = 'Chủ Nhật';
        break;
      default:
        dayName = 'không xác định';
    }
    return 'Hôm nay là $dayName';
  }

  String getFormattedDate() {
    final now = DateTime.now().toLocal();
    final formatter = DateFormat('dd/MM/yyyy', 'vi_VN');
    return 'Hôm nay là ngày ${formatter.format(now)}';
  }

  String getFormattedTime() {
    final now = DateTime.now().toLocal();
    final formatter = DateFormat('HH:mm', 'vi_VN');
    return 'Thời gian hiện tại là: ${formatter.format(now)}';
  }

  void _handleSubmitted(String text) async {
    if (text.isEmpty) return;

    _textController.clear();
    setState(() {
      _messages.add(ChatMessage(
        content: text,
        isUser: true,
        timestamp: DateTime.now(),
      ));
      _isLoading = true;
    });

    String response = '';
    String lowercaseText = text.toLowerCase().trim();

    try {
      if (isDayOfWeekQuery(lowercaseText)) {
        response = getDayOfWeek();
      } else if (isDateQuery(lowercaseText)) {
        response = getFormattedDate();
      } else if (isTimeQuery(lowercaseText)) {
        response = getFormattedTime();
      }
      // Xử lý câu hỏi về sensor
      else if (lowercaseText.contains('nhiệt độ') ||
          lowercaseText.contains('nhiet do') ||
          lowercaseText.contains('nhiệt')) {
        final sensorData = await getSensorData();
        double temp = double.parse(sensorData['temperature'].toString());
        response = 'Nhiệt độ hiện tại là: ${temp.toStringAsFixed(1)}°C';
      } else if (lowercaseText.contains('độ ẩm') ||
          lowercaseText.contains('do am') ||
          lowercaseText.contains('độ ẩm không khí')) {
        final sensorData = await getSensorData();
        double humidity = double.parse(sensorData['humidity'].toString());
        response = 'Độ ẩm hiện tại là: ${humidity.toStringAsFixed(1)}%';
      } else if (lowercaseText.contains('khoảng cách') ||
          lowercaseText.contains('khoang cach') ||
          lowercaseText.contains('đo khoảng cách')) {
        final sensorData = await getSensorData();
        double distance = double.parse(sensorData['distance'].toString());
        response = 'Khoảng cách hiện tại là: ${distance.toStringAsFixed(1)}cm';
      }
      // Gửi các câu hỏi khác đến server
      else {
        final res = await http.post(
          Uri.parse('$serverUrl/chat'),
          headers: {'Content-Type': 'application/json'},
          body: json.encode({'message': text}),
        );

        if (res.statusCode == 200) {
          final data = json.decode(res.body);
          response = data['reply'];
        } else {
          throw Exception('Server error: ${res.statusCode}');
        }
      }
    } catch (e) {
      print('Error: $e');
      response = 'Xin lỗi, đã có lỗi xảy ra. Vui lòng thử lại sau.';
    }

    setState(() {
      _messages.add(ChatMessage(
        content: response,
        isUser: false,
        timestamp: DateTime.now(),
      ));
      _isLoading = false;
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Widget _buildMessage(ChatMessage message) {
    return Align(
      alignment: message.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: EdgeInsets.symmetric(vertical: 4, horizontal: 8),
        padding: EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: message.isUser ? Colors.blue[100] : Colors.grey[200],
          borderRadius: BorderRadius.circular(12),
        ),
        constraints:
            BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.7),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MarkdownBody(data: message.content),
            Text(
              DateFormat('HH:mm').format(message.timestamp),
              style: TextStyle(fontSize: 10, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Smart Home Assistant'),
        actions: [
          IconButton(
            icon: Icon(Icons.delete),
            onPressed: () {
              setState(() {
                _messages.clear();
                _addSystemMessage();
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Đã xóa lịch sử chat')),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              reverse: true,
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                return _buildMessage(_messages[_messages.length - 1 - index]);
              },
            ),
          ),
          if (_isLoading)
            Padding(
              padding: EdgeInsets.all(8),
              child: CircularProgressIndicator(),
            ),
          Container(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: Colors.grey)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: TextField(
                      controller: _textController,
                      decoration: InputDecoration(
                        hintText: 'Nhập tin nhắn...',
                        border: InputBorder.none,
                      ),
                      onSubmitted: _handleSubmitted,
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.send),
                  onPressed: () => _handleSubmitted(_textController.text),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
