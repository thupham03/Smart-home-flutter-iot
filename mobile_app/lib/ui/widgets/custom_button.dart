import 'package:flutter/material.dart';

class CustomButton extends StatelessWidget {
  final VoidCallback onPressed;
  final bool isListening;

  const CustomButton(
      {Key? key, required this.onPressed, required this.isListening})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      onPressed: onPressed,
      child: Icon(isListening ? Icons.mic : Icons.mic_none),
    );
  }
}
