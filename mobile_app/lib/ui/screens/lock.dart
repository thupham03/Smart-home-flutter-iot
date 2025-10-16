import 'dart:typed_data';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class ImageLabelEntry {
  final Uint8List imageData;
  final String label;
  final DateTime timestamp;

  ImageLabelEntry(this.imageData, this.label, this.timestamp);

  Map<String, dynamic> toMap() {
    return {
      'imageData': base64Encode(imageData),
      'label': label,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  // Convert from Map to object
  static ImageLabelEntry fromMap(Map<String, dynamic> map) {
    return ImageLabelEntry(
      base64Decode(map['imageData']),
      map['label'],
      DateTime.parse(map['timestamp']),
    );
  }
}

class AdafruitCameraScreen extends StatefulWidget {
  final Function(
          String password, MqttServerClient client, String esp32CommandTopic)?
      onUnlock;

  const AdafruitCameraScreen({this.onUnlock});

  @override
  _AdafruitCameraScreenState createState() => _AdafruitCameraScreenState();
}

class _AdafruitCameraScreenState extends State<AdafruitCameraScreen> {
  late MqttServerClient _client;
  final String _broker = 'io.adafruit.com';
  final String _username = dotenv.env['ADAFRUIT_IO_USERNAME']!;
  final String _key = dotenv.env['ADAFRUIT_IO_KEY']!;
  final String _esp32CommandTopic = 'thup/feeds/voice';
  final String _cameraFeedName = 'thup/feeds/commandresponse';
  final String _labelFeedName = 'thup/feeds/label';

  Uint8List? _imageData;
  String? _labelText;
  String? _labelText1;
  bool _isConnected = false;
  bool _isUnlocked = false;
  List<ImageLabelEntry> _imageLabelList = [];

  @override
  void initState() {
    super.initState();
    _initializeMqtt();
    _loadImageLabelList();
  }

  void _initializeMqtt() async {
    _client = MqttServerClient(_broker, '');
    _client.port = 1883;
    _client.logging(on: true);
    _client.keepAlivePeriod = 60;

    final connMessage = MqttConnectMessage()
        .withClientIdentifier('flutter_client')
        .startClean(); // Gửi kết nối sạch

    _client.connectionMessage = connMessage;

    try {
      // Cố gắng kết nối
      final connectionStatus = await _client.connect(_username, _key);

      // Kiểm tra trạng thái kết nối
      if (connectionStatus?.state == MqttConnectionState.connected) {
        setState(() => _isConnected = true);
        print('Connected to MQTT Broker');

        // Đăng ký các topic
        _client.subscribe(_cameraFeedName, MqttQos.atMostOnce);
        _client.subscribe(_labelFeedName, MqttQos.atMostOnce);
        _client.subscribe(_esp32CommandTopic, MqttQos.atMostOnce);

        // Lắng nghe thông điệp
        _client.updates!.listen(_onMessageReceived);
      } else {
        setState(() => _isConnected = false);
        print('Failed to connect: ${connectionStatus?.state}');
        _client.disconnect();
      }
    } catch (e) {
      setState(() => _isConnected = false);
      print('Error: $e');
      _client.disconnect();
    }
  }

  void _onMessageReceived(List<MqttReceivedMessage<MqttMessage>> messages) {
    final message = messages[0].payload as MqttPublishMessage;
    final payload =
        MqttPublishPayload.bytesToStringAsString(message.payload.message);

    if (messages[0].topic == _cameraFeedName) {
      setState(() {
        try {
          _imageData = base64Decode(payload);
        } catch (e) {
          _imageData = null;
          print("Lỗi giải mã base64: $e");
        }
      });
    } else if (messages[0].topic == _labelFeedName) {
      setState(() {
        _labelText = payload;
        if (_imageData != null && _labelText != null && _labelText != 'empty') {
          _imageLabelList
              .add(ImageLabelEntry(_imageData!, _labelText!, DateTime.now()));
          _saveImageLabelList();
          if (['phuongthuy', 'huy', ''].contains(_labelText)) {
            _navigateToPasswordScreen();
          }
        }
      });
    } else if (messages[0].topic == _esp32CommandTopic) {
      setState(() {
        _labelText1 = payload;
        if (_labelText1 == "unlock") {
          _isUnlocked = true;
        }
        if (_labelText1 == "LOCK") {
          _isUnlocked = false;
        }
      });
    }
  }

  void _publishMessage(MqttServerClient client, String topic, String message) {
    final builder = MqttClientPayloadBuilder();
    builder.addString(message);
    client.publishMessage(topic, MqttQos.atLeastOnce, builder.payload!);
  }

  void _navigateToPasswordScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PasswordScreen(
          onUnlock: widget.onUnlock ?? _defaultUnlock,
          client: _client,
          esp32CommandTopic: _esp32CommandTopic,
        ),
      ),
    );
  }

  void _defaultUnlock(
      String password, MqttServerClient client, String esp32CommandTopic) {
    if (password == '8585') {
      print("Password authentication successful!");
      _publishMessage(client, esp32CommandTopic, 'unlock');
      Future.delayed(Duration(seconds: 30), () {
        _publishMessage(client, esp32CommandTopic, 'LOCK');
      });
    }
  }

  void _navigateToHistoryScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => HistoryScreen(imageLabelList: _imageLabelList),
      ),
    );
  }

  // Save data to SharedPreferences
  Future<void> _saveImageLabelList() async {
    final prefs = await SharedPreferences.getInstance();
    List<String> encodedList =
        _imageLabelList.map((entry) => jsonEncode(entry.toMap())).toList();
    prefs.setStringList('imageLabelList', encodedList);
  }

  // Load data from SharedPreferences
  Future<void> _loadImageLabelList() async {
    final prefs = await SharedPreferences.getInstance();
    List<String>? encodedList = prefs.getStringList('imageLabelList');
    if (encodedList != null) {
      setState(() {
        _imageLabelList = encodedList
            .map((entry) => ImageLabelEntry.fromMap(jsonDecode(entry)))
            .toList();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('ESP32 cam'),
      ),
      body: Center(
        child: Column(
          children: [
            // Display image if available
            _imageData != null
                ? Image.memory(_imageData!)
                : Text('No image received',
                    style: TextStyle(color: Colors.grey)),
            Spacer(), // Push content down

            // Lock icon
            Icon(
              _isUnlocked ? Icons.lock_open : Icons.lock,
              size: 100,
              color: _isUnlocked ? Colors.green : Colors.red,
            ),
            SizedBox(height: 30),

            // History icon
            IconButton(
              icon: Icon(Icons.history),
              iconSize: 50,
              onPressed: _navigateToHistoryScreen,
            ),
            SizedBox(height: 20),

            // Connection status
            _isConnected
                ? Text('Connected', style: TextStyle(color: Colors.green))
                : Text('Disconnected', style: TextStyle(color: Colors.red)),
            SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

class PasswordScreen extends StatefulWidget {
  final Function(
          String password, MqttServerClient client, String esp32CommandTopic)
      onUnlock;
  final MqttServerClient client;
  final String esp32CommandTopic;

  PasswordScreen(
      {required this.onUnlock,
      required this.client,
      required this.esp32CommandTopic});

  @override
  _PasswordScreenState createState() => _PasswordScreenState();
}

class _PasswordScreenState extends State<PasswordScreen> {
  List<String> _passwordDigits = ['', '', '', ''];
  int _currentIndex = 0;

  void _handleDigitInput(String digit) {
    if (_currentIndex < 4) {
      setState(() {
        _passwordDigits[_currentIndex] = digit;
        _currentIndex++;
      });
      if (_currentIndex == 4) {
        widget.onUnlock(
            _passwordDigits.join(), widget.client, widget.esp32CommandTopic);
      }
      if (_passwordDigits.join() == '8585') {
        Navigator.pop(context);
      }
    }
  }

  void _clearInput() {
    setState(() {
      _passwordDigits = ['', '', '', ''];
      _currentIndex = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Enter Password'),
        backgroundColor: Colors.blue,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Display password as asterisks with squares under the input area
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(4, (index) {
                  return Container(
                    margin: EdgeInsets.symmetric(horizontal: 8),
                    height: 16,
                    width: 16,
                    decoration: BoxDecoration(
                      shape: BoxShape.rectangle,
                      color: _passwordDigits[index].isEmpty
                          ? Colors.grey
                          : Colors.blue,
                    ),
                  );
                }),
              ),
              SizedBox(height: 40),
              // Number pad with custom buttons
              GridView.builder(
                shrinkWrap: true,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                ),
                itemCount: 12, // 10 digits + clear button and action button
                itemBuilder: (context, index) {
                  String buttonText = '';
                  if (index < 9) {
                    buttonText = (index + 1).toString();
                  } else if (index == 9) {
                    buttonText = '0';
                  } else if (index == 10) {
                    buttonText = 'Clear';
                  } else if (index == 11) {
                    buttonText = 'Enter';
                  }

                  return ElevatedButton(
                    onPressed: () {
                      if (buttonText == 'Clear') {
                        _clearInput();
                      } else if (buttonText == 'Enter') {
                        if (_passwordDigits.join().length == 4) {
                          widget.onUnlock(_passwordDigits.join(), widget.client,
                              widget.esp32CommandTopic);
                        }
                      } else {
                        _handleDigitInput(buttonText);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: Colors.blue,
                      padding: EdgeInsets.symmetric(vertical: 20),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      textStyle:
                          TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                    ),
                    child: Text(buttonText),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HistoryScreen extends StatefulWidget {
  final List<ImageLabelEntry> imageLabelList;

  HistoryScreen({required this.imageLabelList});

  @override
  _HistoryScreenState createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  DateTimeRange? _selectedDateRange;
  String? _selectedLabel;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('History')),
      body: Column(
        children: [
          // Nút để mở hộp thoại đặt lịch xem
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: ElevatedButton(
              onPressed: _showFilterDialog,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue, // Background color
                foregroundColor: Colors.white, // Text color
              ),
              child: Text('Xem lịch sử theo thời gian'),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _filteredList().length,
              itemBuilder: (context, index) {
                final entry = _filteredList()[index];
                return Dismissible(
                  key: Key(entry.timestamp.toIso8601String()),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    color: Colors.red,
                    alignment: Alignment.centerRight,
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: Icon(Icons.delete, color: Colors.white),
                  ),
                  onDismissed: (direction) {
                    setState(() {
                      widget.imageLabelList.removeAt(index);
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('${entry.label} đã được xóa'),
                      ),
                    );
                  },
                  child: ListTile(
                    leading: Image.memory(entry.imageData),
                    title: Text(entry.label),
                    subtitle: Text(entry.timestamp.toIso8601String()),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => DetailScreen(entry: entry),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // Hàm hiển thị hộp thoại lọc
  void _showFilterDialog() async {
    DateTimeRange? pickedDateRange = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (pickedDateRange != null) {
      setState(() {
        _selectedDateRange = pickedDateRange;
      });
    }

    // Hiển thị danh sách các nhãn để chọn
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Chọn nhãn để xem'),
          content: DropdownButton<String>(
            isExpanded: true,
            value: _selectedLabel,
            hint: Text('Chọn nhãn'),
            items: [
              'huy',
              'phuongthuy',
              'thupham',
            ].map((String label) {
              return DropdownMenuItem<String>(
                value: label,
                child: Text(label),
              );
            }).toList(),
            onChanged: (String? value) {
              setState(() {
                _selectedLabel = value;
              });
              Navigator.of(context).pop(); // Đóng hộp thoại sau khi chọn
            },
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: Text('Đóng'),
            ),
          ],
        );
      },
    );
  }

  // Hàm lọc danh sách dựa trên khoảng thời gian và nhãn
  List<ImageLabelEntry> _filteredList() {
    return widget.imageLabelList.where((entry) {
      final inDateRange = _selectedDateRange == null ||
          (entry.timestamp.isAfter(_selectedDateRange!.start) &&
              entry.timestamp.isBefore(_selectedDateRange!.end));
      final matchLabel =
          _selectedLabel == null || entry.label == _selectedLabel;
      return inDateRange && matchLabel;
    }).toList();
  }
}

class DetailScreen extends StatelessWidget {
  final ImageLabelEntry entry;

  DetailScreen({required this.entry});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Detail View')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Display image
            Image.memory(entry.imageData),
            SizedBox(height: 20),

            // Display label and timestamp
            Text('Label: ${entry.label}', style: TextStyle(fontSize: 18)),
            SizedBox(height: 10),
            Text('Timestamp: ${entry.timestamp.toIso8601String()}',
                style: TextStyle(fontSize: 16)),
          ],
        ),
      ),
    );
  }
}
