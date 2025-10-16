import 'package:http/http.dart' as http;
import 'dart:convert';

class GeminiService {
  final String serverUrl =
      'https://521d-2001-ee0-1b2a-371f-1ce2-43ac-cd2c-24b2.ngrok-free.app';

  Future<String> sendMessage(String message) async {
    try {
      final response = await http
          .post(
            Uri.parse('$serverUrl/chat'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'message': message}),
          )
          .timeout(Duration(seconds: 30));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['reply'];
      } else {
        throw Exception('Failed to get response');
      }
    } catch (e) {
      return 'Error: $e';
    }
  }
}
