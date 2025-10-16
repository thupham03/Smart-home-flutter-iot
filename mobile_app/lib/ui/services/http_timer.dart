import 'package:http/http.dart' as http;

Future<void> sendScheduleTime(int hour, int minute, String deviceId) async {
  final url = Uri.parse('hhttp://192.168.137.99:8386/schedule');
  final response = await http.post(
    url,
    body: {
      'hour': hour.toString(),
      'minute': minute.toString(),
      'device_id': deviceId,
    },
  );
  if (response.statusCode == 200) {
    print('Schedule time sent successfully');
  } else {
    print('Failed to send schedule time');
  }
}
