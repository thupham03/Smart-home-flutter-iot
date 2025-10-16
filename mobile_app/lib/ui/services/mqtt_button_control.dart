import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class MqttButtonControl {
  final String broker = 'io.adafruit.com';
  final String username = dotenv.env['ADAFRUIT_IO_USERNAME']!;
  final String key = dotenv.env['ADAFRUIT_IO_KEY']!;
  final int port = 1883;
  late MqttServerClient _client;

  MqttButtonControl() {
    _client = MqttServerClient(broker, '');
    _client.port = port;
    _client.logging(on: true);
    _client.keepAlivePeriod = 20;

    final connMessage =
        MqttConnectMessage().authenticateAs(username, key).startClean();
    _client.connectionMessage = connMessage;
  }

  Future<void> connect() async {
    try {
      await _client.connect();
      print('Connected to MQTT');
    } catch (e) {
      print('Connection failed: $e');
      _client.disconnect();
    }
  }

  // Hàm riêng để gửi lệnh lên topic "voice"
  void sendVoiceCommand(String command) {
    final topic = '$username/feeds/voice';
    final builder = MqttClientPayloadBuilder();
    builder.addString(command);
    _client.publishMessage(topic, MqttQos.atMostOnce, builder.payload!);
    print('Published command "$command" to topic: $topic');
  }

  void subscribe(String topic, Function(String) onMessage) {
    _client.subscribe(topic, MqttQos.atMostOnce);
    _client.updates!.listen((List<MqttReceivedMessage<MqttMessage>> c) {
      final MqttPublishMessage recMess = c[0].payload as MqttPublishMessage;
      final String message =
          MqttPublishPayload.bytesToStringAsString(recMess.payload.message);
      onMessage(message);
    });
  }

  void disconnect() {
    _client.disconnect();
  }
}
