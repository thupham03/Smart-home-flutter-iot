import 'package:flutter/material.dart';

class UserHeader extends StatelessWidget {
  const UserHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 40.0, left: 25.0, right: 25.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Xin chào ',
            style: TextStyle(
              fontSize: 22,
              color: Colors.black,
            ),
          ),
          const SizedBox(width: 16),
          // CircleAvatar(
          //   radius: 25,
          //   backgroundColor: const Color.fromARGB(146, 236, 245, 251),
          //   child: ClipOval(
          //     child: Image.asset(
          //       'assets/images/user.png',
          //       width: 25,
          //       height: 25,
          //     ),
          //   ),
          // ),
        ],
      ),
    );
  }
}
