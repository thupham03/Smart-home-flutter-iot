import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:local_auth/local_auth.dart';
import 'package:smart_home_app/ui/screens/loginpage.dart';
import 'package:smart_home_app/ui/widgets/custom_bottom_navigation_bar.dart';

class Wrapper extends StatefulWidget {
  const Wrapper({Key? key}) : super(key: key);

  @override
  State<Wrapper> createState() => _WrapperState();
}

class _WrapperState extends State<Wrapper> {
  bool _isAttemptingBiometricLogin = true;
  bool _biometricAuthenticated = false;

  Future<void> _attemptBiometricLogin() async {
    final biometricEnabled = await isBiometricEnabled();
    if (biometricEnabled) {
      final LocalAuthentication auth = LocalAuthentication();
      try {
        final authenticated = await auth.authenticate(
          localizedReason: 'Xác thực để đăng nhập',
          options: const AuthenticationOptions(
            stickyAuth: true,
            biometricOnly: true,
          ),
        );

        if (authenticated) {
          _biometricAuthenticated = true; // Đánh dấu xác thực thành công
          final credentials = await getUserCredentials();
          if (credentials['email']!.isNotEmpty &&
              credentials['password']!.isNotEmpty) {
            await FirebaseAuth.instance.signInWithEmailAndPassword(
              email: credentials['email']!,
              password: credentials['password']!,
            );
          }
        }
      } catch (e) {
        debugPrint("Biometric authentication failed: $e");
      }
    }
    setState(() {
      _isAttemptingBiometricLogin = false;
    });
  }

  @override
  void initState() {
    super.initState();
    _attemptBiometricLogin();
  }

  @override
  Widget build(BuildContext context) {
    if (_isAttemptingBiometricLogin) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (!_biometricAuthenticated) {
      // Nếu sinh trắc học thất bại hoặc bị hủy, quay lại trang đăng nhập
      return const LoginPage();
    }

    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasData) {
          // Nếu người dùng đã đăng nhập
          return const CustomBottomNavigationBar();
        }

        // Nếu người dùng chưa đăng nhập
        return const LoginPage();
      },
    );
  }
}
