import 'package:flutter/material.dart';
import 'package:namer_app/theme/app_colors.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppDarkBackground,
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: 30.0, vertical: 60.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(height: 50),
            
            // LiveChat Logo and Text
            _LiveChatLogo(),
            
            SizedBox(height: 60),

            // Username/Email/Phone Input Field
            _InputField(
              hintText: 'Username / email / phone', 
              icon: Icons.person_outline,
            ),
            
            SizedBox(height: 20),
            
            // Password Input Field
            _InputField(
              hintText: 'Password',
              icon: Icons.lock_outline,
              isPassword: true,
            ),

            // Forgot my password
            Align(
              alignment: Alignment.centerLeft,
              child: _ForgotPasswordButton(),
            ),
            
            SizedBox(height: 40),

            // Login Button 
            _ActionButton(
              text: 'Login',
              icon: Icons.vpn_key_outlined,
              color: AppPrimaryColor,
            ),
            
            SizedBox(height: 20),

            // Sign Up Button 
            _ActionButton(
              text: 'Sign up',
              color: AppPrimaryColor,
              isSecondary: true, 
            ),
          ],
        ),
      ),
    );
  }
}


// HELPER WIDGETS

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
            border: Border.all(color: AppPrimaryColor.withOpacity(0.4), width: 2),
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

  const _InputField({
    required this.hintText,
    required this.icon,
    this.isPassword = false,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      obscureText: isPassword,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(color: Colors.grey[600]),
        filled: true,
        fillColor: Colors.white.withOpacity(0.1), 
        prefixIcon: const Icon(Icons.person_outline, color: AppPrimaryColor), 
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15.0), 
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String text;
  final IconData? icon;
  final Color color;
  final bool isSecondary;

  const _ActionButton({
    required this.text,
    this.icon,
    required this.color,
    this.isSecondary = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: ElevatedButton.icon(
        onPressed: () {}, 
        icon: icon != null 
              ? Icon(icon, color: Colors.white) 
              : const SizedBox.shrink(),
        label: Text(
          text,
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
        style: TextStyle(
          color: Colors.white70, 
          fontSize: 14,
        ),
      ),
    );
  }
}