import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:namer_app/theme/app_colors.dart'; // Keep your existing theme import
//import 'signup_screen.dart'; // Make sure you import your SignupScreen
import 'package:flutter/foundation.dart'; // Required for kIsWeb and defaultTargetPlatform

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // --- CONTROLLERS ---
  final TextEditingController _identifierController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isLoading = false;

  //CONFIGURATION
  // 1. If you are using a PHYSICAL DEVICE, set this to true and enter your IP below.
  static const bool _usePhysicalDevice = false;
  static const String _physicalDeviceIp =
      'http://192.168.1.5:3000'; // CHANGE THIS for real phones

  // 2. Automatic Detection Logic
  String get _baseUrl {
    // If we forced physical device mode, use that IP
    if (_usePhysicalDevice) {
      return _physicalDeviceIp;
    }

    // Check if running on Web
    if (kIsWeb) {
      return 'http://localhost:3000';
    }

    // Check if running on Android (Emulator)
    else if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3000';
    }

    // Check if running on iOS (Simulator)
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
        // SUCCESS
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
        // ERROR
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text('Login Failed: ${response.body}'),
                backgroundColor: Colors.red),
          );
        }
      }
    } catch (e) {
      // NETWORK ERROR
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
            const _LiveChatLogo(),

            const SizedBox(height: 60),

            // Username/Email/Phone Input Field
            _InputField(
              controller: _identifierController, // <--- Connected Controller
              hintText: 'Username',
              icon: Icons.person_outline,
            ),

            const SizedBox(height: 20),

            // Password Input Field
            _InputField(
              controller: _passwordController, //Connected Controller
              hintText: 'Password',
              icon: Icons.lock_outline,
              isPassword: true,
            ),

            // Forgot my password
            const Align(
              alignment: Alignment.centerLeft,
              child: _ForgotPasswordButton(),
            ),

            const SizedBox(height: 40),

            // Login Button
            _ActionButton(
              text: 'Login',
              icon: Icons.vpn_key_outlined,
              color: AppPrimaryColor,
              onPressed: _handleLogin, //Connected Logic
              isLoading: _isLoading, //Loading State
            ),

            const SizedBox(height: 20),

            // Sign Up Button
            const _ActionButton(
              text: 'Sign up',
              color: AppPrimaryColor,
              isSecondary: true,
              // onPressed: () {
              //   Navigator.push(
              //     context,
              //     MaterialPageRoute(builder: (context) => SignupPage()),
              //   );
              //},
            ),
          ],
        ),
      ),
    );
  }
}

// --- HELPER WIDGETS (Updated to accept controllers and actions) ---

class _LiveChatLogo extends StatelessWidget {
  const _LiveChatLogo();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            color: AppPrimaryColor.withOpacity(0.1),
            shape: BoxShape.circle,
            border: Border.all(
              color: AppPrimaryColor.withOpacity(0.4),
              width: 2,
            ),
          ),
          child: const Center(
            child: Icon(
              Icons.chat_bubble_outline,
              color: AppPrimaryColor,
              size: 50,
            ),
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'LiveChat',
          style: TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}

class _InputField extends StatelessWidget {
  final String hintText;
  final IconData icon;
  final bool isPassword;
  final TextEditingController? controller; // Added Controller

  const _InputField({
    required this.hintText,
    required this.icon,
    this.isPassword = false,
    this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: isPassword,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(color: Colors.grey[600]),
        filled: true,
        fillColor: Colors.white.withOpacity(0.1),
        // I fixed a bug here: used 'icon' variable instead of hardcoded person_outline
        prefixIcon: Icon(icon, color: AppPrimaryColor),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15.0),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 15,
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String text;
  final IconData? icon;
  final Color color;
  final bool isSecondary;
  final VoidCallback? onPressed; // Added callback
  final bool isLoading; // Added loading state

  const _ActionButton({
    required this.text,
    this.icon,
    required this.color,
    this.isSecondary = false,
    this.onPressed,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: ElevatedButton.icon(
        onPressed: isLoading ? null : onPressed, // Disable if loading
        icon: isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                    color: Colors.white, strokeWidth: 2))
            : (icon != null
                ? Icon(icon, color: Colors.white)
                : const SizedBox.shrink()),
        label: Text(
          isLoading ? 'Please wait...' : text,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: isSecondary ? color.withOpacity(0.8) : color,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15.0),
          ),
        ),
      ),
    );
  }
}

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
