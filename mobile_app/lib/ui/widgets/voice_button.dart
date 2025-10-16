import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'dart:async';
import 'package:smart_home_app/ui/services/http_voice_process.dart';

class VoiceButton extends StatefulWidget {
  const VoiceButton({Key? key}) : super(key: key);

  @override
  _VoiceButtonState createState() => _VoiceButtonState();
}

class _VoiceButtonState extends State<VoiceButton> {
  late stt.SpeechToText _speech;
  bool _isListening = false;
  String _text = '';
  String _statusMessage = 'Nhấn nút để bắt đầu nói';
  Timer? _silenceTimer;
  bool _isProcessing = false;

  static const int silenceThreshold = 2; // Seconds of silence before stopping
  static const int maxListeningDuration = 10; // Maximum seconds to listen

  @override
  void initState() {
    super.initState();
    _initializeSpeech();
  }

  @override
  void dispose() {
    _silenceTimer?.cancel();
    _speech.stop();
    super.dispose();
  }

  Future<void> _initializeSpeech() async {
    _speech = stt.SpeechToText();
    bool available = await _speech.initialize(
      onStatus: (status) => print('Speech status: $status'),
      onError: (error) => print('Speech error: $error'),
      debugLogging: true,
    );
    if (!available) {
      setState(() {
        _statusMessage = 'Thiết bị không hỗ trợ SpeechToText';
      });
    }
  }

  void _handleSpeechStatus(String status) {
    print('Speech status: $status');
    if (status == 'done' && _isListening) {
      _stopListening();
    }
  }

  void _handleSpeechError(dynamic error) {
    print('Speech error: $error');
    setState(() {
      _statusMessage = 'Có lỗi xảy ra: ${error.errorMsg}';
      _isListening = false;
    });
  }

  void _resetSilenceTimer() {
    _silenceTimer?.cancel();
    _silenceTimer = Timer(const Duration(seconds: silenceThreshold), () {
      if (_isListening && !_isProcessing) {
        _stopListening();
      }
    });
  }

  Future<void> _startListening() async {
    if (_isProcessing) return;

    setState(() {
      _text = '';
      _isListening = true;
      _statusMessage = 'Đang lắng nghe...';
    });

    try {
      await _speech.listen(
        onResult: _handleSpeechResult,
        listenFor: const Duration(seconds: maxListeningDuration),
        localeId: 'vi-VN',
        cancelOnError: true,
        partialResults: true,
        listenMode: stt.ListenMode.confirmation,
      );

      // Set a maximum listening duration
      Timer(const Duration(seconds: maxListeningDuration), () {
        if (_isListening) {
          _stopListening();
        }
      });
    } catch (e) {
      setState(() {
        _statusMessage = 'Lỗi khi bắt đầu nghe: $e';
        _isListening = false;
      });
    }
  }

  Future<void> _stopListening() async {
    if (!_isListening || _isProcessing) return;

    setState(() {
      _isProcessing = true;
    });

    await _speech.stop();
    _silenceTimer?.cancel();

    setState(() {
      _isListening = false;
      _statusMessage = 'Đang xử lý...';
    });

    if (_text.isNotEmpty) {
      try {
        await sendTextToServer(_text);
        setState(() {
          _statusMessage = 'Đã xử lý thành công';
        });
      } catch (e) {
        setState(() {
          _statusMessage = 'Lỗi khi gửi lệnh: $e';
        });
      }
    } else {
      setState(() {
        _statusMessage = 'Không nhận được giọng nói';
      });
    }

    setState(() {
      _isProcessing = false;
      if (_statusMessage == 'Đang xử lý...') {
        _statusMessage = 'Nhấn nút để bắt đầu nói';
      }
    });
  }

  void _handleSpeechResult(result) {
    setState(() {
      _text = result.recognizedWords;
    });
    _resetSilenceTimer();
  }

  Future<void> _toggleListening() async {
    if (_isListening) {
      await _stopListening();
    } else {
      await _startListening();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Container(
          padding: const EdgeInsets.all(16.0),
          margin: const EdgeInsets.symmetric(horizontal: 16.0),
          decoration: BoxDecoration(
            color: Colors.grey[200],
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            _text.isEmpty ? 'Văn bản sẽ hiển thị ở đây' : _text,
            style: const TextStyle(fontSize: 18, color: Colors.black87),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 20),
        Stack(
          alignment: Alignment.center,
          children: [
            FloatingActionButton(
              onPressed: !_isProcessing ? _toggleListening : null,
              backgroundColor: _isListening
                  ? Colors.red
                  : _isProcessing
                      ? Colors.grey
                      : Colors.blue,
              child: Icon(_isListening ? Icons.mic : Icons.mic_none),
            ),
            if (_isProcessing)
              const CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(
            _statusMessage,
            style: TextStyle(
              fontSize: 16,
              color: _statusMessage.contains('Lỗi') ? Colors.red : Colors.green,
            ),
          ),
        ),
      ],
    );
  }
}
