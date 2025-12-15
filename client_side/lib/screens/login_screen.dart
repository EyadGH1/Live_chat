import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:namer_app/theme/app_colors.dart';
import 'signup_screen.dart';
import 'package:flutter/foundation.dart'; // Required for kIsWeb and defaultTargetPlatform
import 'package:namer_app/helpers/logo.dart';
import 'package:namer_app/helpers/InputField.dart';
import 'package:namer_app/helpers/action_button.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => LoginScreenState();
}

class LoginScreenState extends State<LoginScreen> {
  //controllers
  final TextEditingController _identifierController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = false;

  //configuration for server URL
  // 1. If you are using a physical devie set this to true and enter your IP below.
  static const bool _usePhysicalDevice = false;
  static const String _physicalDeviceIp = 'http://192.168.1.5:3000';

  // 2. Automatic Detection Logic
  String get _baseUrl {
    if (_usePhysicalDevice) {
      return _physicalDeviceIp;
    }

    // Check if running on Web
    if (kIsWeb) {
      return 'http://localhost:3000';
    }

    // Check if running on Android Emulator
    else if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3000';
    }

    // Check if running on iOS Simulator
    else if (defaultTargetPlatform == TargetPlatform.iOS) {
      return 'http://127.0.0.1:3000';
    }

    // Fallback for other platforms
    return 'http://localhost:3000';
  }

  Future<void> _handleLogin() async {
    final String identifier = _identifierController.text.trim();
    final String password = _passwordController.text.trim();

    if (identifier.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in all fields')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final url = Uri.parse('$_baseUrl/users/login');

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'username': identifier,
          'password': password,
        }),
      );

      if (response.statusCode == 200) {
        // success
        final data = jsonDecode(response.body);
        print("Login Success: $data");

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Login Successful!'),
                backgroundColor: Colors.green),
          );
          context.go("/home");
        }
      } else {
        // error
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text('Login Failed: ${response.body}'),
                backgroundColor: Colors.red),
          );
        }
      }
    } catch (e) {
      // network error
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Connection Error. Check server.')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppDarkBackground,
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 30.0, vertical: 60.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: 50),

            // LiveChat Logo and Text
            const LiveChatLogo(),

            const SizedBox(height: 60),

            // Username/Email/Phone Input Field
            InputField(
              hintText: 'Username',
              icon: Icons.person_outline,
              controller: _identifierController,
            ),

            const SizedBox(height: 20),

            // Password Input Field
            InputField(
              hintText: 'Password',
              icon: Icons.lock_outline,
              controller: _passwordController,
              isPassword: true,
            ),

            // Forgot my password
            const Align(
              alignment: Alignment.centerLeft,
              child: _ForgotPasswordButton(),
            ),

            const SizedBox(height: 40),

            // Login Button
            ActionButton(
              text: 'Login',
              icon: Icons.vpn_key_outlined,
              color: AppPrimaryColor,
              onPressed: _handleLogin, //Connected Logic
              isLoading: _isLoading, //Loading State
            ),

            const SizedBox(height: 20),

            // Sign Up Button
            ActionButton(
              text: 'Sign up',
              color: AppPrimaryColor,
              isSecondary: true,
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => SignupPage()),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

// helper widget
class _ForgotPasswordButton extends StatelessWidget {
  const _ForgotPasswordButton();

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: () {},
      child: const Text(
        'I forgot my password',
        style: TextStyle(color: Colors.white70, fontSize: 14),
      ),
    );
  }
}
