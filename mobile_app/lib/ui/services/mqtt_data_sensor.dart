import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class MQTTService {
  final String broker = 'io.adafruit.com';
  final int port = 1883;
  final String clientIdentifier = 'FlutterClient';
  final String username = dotenv.env['ADAFRUIT_IO_USERNAME']!;
  final String key = dotenv.env['ADAFRUIT_IO_KEY']!;

  MqttServerClient? client;
  Function(String feed, String value)? onDataReceived;

  Future<void> connect() async {
    client = MqttServerClient(broker, clientIdentifier);
    client!.port = port;
    client!.keepAlivePeriod = 20;

    final connMessage =
        MqttConnectMessage().authenticateAs(username, key).startClean();
    client!.connectionMessage = connMessage;

    try {
      await client!.connect();
      print('Connected to Adafruit IO');
      _subscribeToFeeds();
    } catch (e) {
      print('Connection failed: $e');
      client!.disconnect();
    }

    // Lắng nghe dữ liệu từ các feed
    client!.updates!.listen((List<MqttReceivedMessage<MqttMessage>> c) {
      final recMess = c[0].payload as MqttPublishMessage;
      final message =
          MqttPublishPayload.bytesToStringAsString(recMess.payload.message);
      final feed = c[0]
          .topic
          .split('/')
          .last; // Lấy tên feed (temperature, humidity,...)

      if (onDataReceived != null) {
        onDataReceived!(feed, message);
      }
    });
  }

  void _subscribeToFeeds() {
    // Subscribe vào tất cả các feed cần thiết
    final feeds = [
      'temperature',
      'humidity',
      'distance',
      'flameStatus',
      'doorStatus',
    ];

    for (var feed in feeds) {
      client!.subscribe('$username/feeds/$feed', MqttQos.atMostOnce);
      print('Subscribed to: $feed');
    }
  }

  void disconnect() {
    client?.disconnect();
  }
}
