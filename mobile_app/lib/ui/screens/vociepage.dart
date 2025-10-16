import 'package:flutter/material.dart';
import 'package:smart_home_app/ui/widgets/voice_button.dart';

class Vociepage extends StatelessWidget {
  const Vociepage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Điều khiển'),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: const VoiceButton(),
    );
  }
}
