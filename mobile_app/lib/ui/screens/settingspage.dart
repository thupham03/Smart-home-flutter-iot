import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_home_app/ui/styles/theme_provider.dart'; // Import ThemeProvider
import 'loginpage.dart';

class Settingspage extends StatefulWidget {
  const Settingspage({super.key});

  @override
  State<Settingspage> createState() => _SettingspageState();
}

class _SettingspageState extends State<Settingspage> {
  Future<void> _signOut() async {
    await FirebaseAuth.instance.signOut();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => const LoginPage(),
      ),
    );
  }

  Future<void> clearSavedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('email'); // Xóa email đã lưu
    await prefs.remove('password'); // Xóa mật khẩu đã lưu
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text('Cài đặt'),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20),
          ListTile(
            leading: const Icon(Icons.brightness_6),
            title: const Text('Chế độ tối'),
            trailing: Switch(
              value: themeProvider.mode == ThemeMode.dark,
              onChanged: (value) {
                themeProvider.toggleMode();
              },
              activeColor: Colors.green,
            ),
          ),
          ListTile(
            leading: const Icon(Icons.help),
            title: const Text('Trợ giúp & Hỗ trợ'),
            onTap: () {},
          ),
          ListTile(
            leading: const Icon(Icons.info),
            title: const Text('Về ứng dụng'),
            onTap: () {},
          ),
          ListTile(
            leading: const Icon(Icons.person),
            title: const Text('Đăng xuất'),
            onTap: () async {
              await _signOut();
              await clearSavedCredentials();
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (context) => const LoginPage()),
              );
            },
          ),
        ],
      ),
    );
  }
}
