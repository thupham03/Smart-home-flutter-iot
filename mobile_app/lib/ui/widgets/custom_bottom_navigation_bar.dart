import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:smart_home_app/ui/screens/homepage.dart';
import 'package:smart_home_app/ui/screens/vociepage.dart';
import 'package:smart_home_app/ui/screens/lock.dart';
import 'package:smart_home_app/ui/screens/notificationpage.dart';
import 'package:smart_home_app/ui/screens/settingspage.dart';

class CustomBottomNavigationBar extends StatefulWidget {
  const CustomBottomNavigationBar({super.key});

  @override
  State<CustomBottomNavigationBar> createState() =>
      _CustomBottomNavigationBarState();
}

class _CustomBottomNavigationBarState extends State<CustomBottomNavigationBar> {
  int _currentIndex = 0;

  final List<Widget> _pages = [
    const Homepage(),
    const Vociepage(),
    const AdafruitCameraScreen(),
    const NotificationPage(),
    const Settingspage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (int newIndex) {
          setState(() {
            _currentIndex = newIndex;
          });
        },
        backgroundColor: Colors.white,
        selectedItemColor: Colors.blue,
        unselectedItemColor: Colors.grey,
        showSelectedLabels: true,
        showUnselectedLabels: true,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Iconsax.home),
            label: "Trang chủ",
          ),
          BottomNavigationBarItem(
            icon: Icon(Iconsax.microphone),
            label: "Giọng nói",
          ),
          BottomNavigationBarItem(
            icon: Icon(Iconsax.lock),
            label: "Khóa cửa",
          ),
          BottomNavigationBarItem(
            icon: Icon(Iconsax.notification),
            label: "Thông báo",
          ),
          BottomNavigationBarItem(
            icon: Icon(Iconsax.setting),
            label: "Cài đặt",
          ),
        ],
      ),
    );
  }
}
