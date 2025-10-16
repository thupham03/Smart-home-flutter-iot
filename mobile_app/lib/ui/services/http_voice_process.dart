import 'package:http/http.dart' as http;
import 'dart:convert';

Future<void> sendTextToServer(String text) async {
  final url =
      Uri.parse("https://9956-113-161-197-197.ngrok-free.app/process_text");
  final response = await http.post(
    url,
    headers: {"Content-Type": "application/json"},
    body: jsonEncode({"text": text}),
  );

  if (response.statusCode == 200) {
    print("Server response: ${response.body}");
  } else {
    print("Failed to send text: ${response.statusCode}");
  }
}
