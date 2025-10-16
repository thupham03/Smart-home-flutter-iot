import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_home_app/ui/widgets/custom_bottom_navigation_bar.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool _isPasswordVisible = false;
  bool _isBiometricAvailable = false;

  @override
  void initState() {
    super.initState();
    _checkBiometricStatus();
  }

  Future<void> _checkBiometricStatus() async {
    final credentials = await getUserCredentials();
    if (credentials['email']!.isNotEmpty &&
        credentials['password']!.isNotEmpty) {
      setState(() {
        _isBiometricAvailable = true;
      });

      final biometricEnabled = await isBiometricEnabled();
      if (biometricEnabled) {
        await biometricLogin();
      }
    }
  }

  Future<void> signIn() async {
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      final biometricEnabled = await isBiometricEnabled();

      if (!biometricEnabled) {
        await askForBiometricActivation();
      } else {
        await saveUserCredentials(
          emailController.text.trim(),
          passwordController.text.trim(),
        );
      }

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => const CustomBottomNavigationBar(),
        ),
      );
    } catch (e) {
      print('Error during signIn: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đăng nhập thất bại. Vui lòng thử lại.')),
      );
    }
  }

  Future<void> askForBiometricActivation() async {
    final shouldEnable = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15), // Bo góc hộp thoại
          ),
          title: Row(
            children: [
              Icon(
                Icons.fingerprint, // Biểu tượng sinh trắc học
                size: 38,
                color: Colors.blueAccent, // Màu sắc nổi bật
              ),
              const SizedBox(width: 10),
              const Text(
                'Kích hoạt đăng nhập nhanh',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          content: const Text(
            'Bạn có muốn bật xác thực sinh trắc học để đăng nhập nhanh hơn trong tương lai không?',
            style: TextStyle(
              fontSize: 18,
              color: Colors.black54,
            ),
          ),
          actionsPadding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          actionsAlignment: MainAxisAlignment.spaceBetween,
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              style: TextButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                foregroundColor: Colors.grey, // Màu nhẹ cho nút "Để sau"
              ),
              child: const Text(
                'Để sau',
                style: TextStyle(fontSize: 18),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10), // Bo góc nút
                ),
                backgroundColor: Colors.blueAccent, // Màu nền nổi bật
              ),
              child: const Text(
                'Đồng ý',
                style: TextStyle(fontSize: 18, color: Colors.white),
              ),
            ),
          ],
        );
      },
    );

    if (shouldEnable == true) {
      await enableBiometric();
      await saveUserCredentials(
        emailController.text.trim(),
        passwordController.text.trim(),
      );
    }
  }

  Future<void> biometricLogin() async {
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
        final credentials = await getUserCredentials();
        if (credentials['email']!.isNotEmpty &&
            credentials['password']!.isNotEmpty) {
          await FirebaseAuth.instance.signInWithEmailAndPassword(
            email: credentials['email']!,
            password: credentials['password']!,
          );

          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (context) => const CustomBottomNavigationBar(),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Thông tin đăng nhập không tồn tại.')),
          );
        }
      }
    } on PlatformException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi xác thực: ${e.message}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Xin chào!',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.blueAccent,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 40),
              TextField(
                controller: emailController,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.email),
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: passwordController,
                obscureText: !_isPasswordVisible,
                decoration: InputDecoration(
                  labelText: 'Mật Khẩu',
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.lock),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _isPasswordVisible
                          ? Icons.visibility
                          : Icons.visibility_off,
                    ),
                    onPressed: () {
                      setState(() {
                        _isPasswordVisible = !_isPasswordVisible;
                      });
                    },
                  ),
                ),
              ),
              const SizedBox(height: 40),
              ElevatedButton(
                onPressed: signIn,
                child: const Text(
                  "Đăng Nhập",
                  style: TextStyle(
                    fontSize: 18,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  backgroundColor: Colors.blueAccent,
                ),
              ),
              const SizedBox(height: 20),
              if (_isBiometricAvailable)
                ElevatedButton(
                  onPressed: biometricLogin,
                  style: ElevatedButton.styleFrom(
                    shape: const CircleBorder(), // Tạo hình tròn cho nút
                    padding: const EdgeInsets.all(
                        20), // Khoảng cách trong nút để trông cân đối
                    backgroundColor: Colors.green, // Màu nền
                    elevation: 5, // Hiệu ứng nổi
                  ),
                  child: const Icon(
                    Icons.fingerprint,
                    size: 36, // Kích thước biểu tượng lớn hơn để nổi bật
                    color: Colors.white, // Màu biểu tượng
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> saveUserCredentials(String email, String password) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString('email', email);
  await prefs.setString('password', password);
}

Future<void> enableBiometric() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setBool('biometric_enabled', true);
}

Future<bool> isBiometricEnabled() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getBool('biometric_enabled') ?? false;
}

Future<Map<String, String>> getUserCredentials() async {
  final prefs = await SharedPreferences.getInstance();
  final email = prefs.getString('email') ?? '';
  final password = prefs.getString('password') ?? '';
  return {'email': email, 'password': password};
}
