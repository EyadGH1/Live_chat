import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../theme/theme_provider.dart';
import '../services/auth_service.dart';
import '../services/chat_service.dart';
import '../models/user.dart';
import '../theme/app_colors.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  User? _currentUser;
  final TextEditingController _nameController = TextEditingController();
  bool _isUpdating = false;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final user = await AuthService().getUser();
    if (user != null) {
      setState(() {
        _currentUser = user;
        _nameController.text = user.displayName ?? "";
      });
    }
  }

  Future<void> _updateProfilePic() async {
    final picker = ImagePicker();
    final XFile? pickedFile = await picker.pickImage(source: ImageSource.gallery);
    
    if (pickedFile != null) {
      setState(() => _isUpdating = true);
      final chatService = context.read<ChatService>();
      final imageUrl = await chatService.uploadImage(File(pickedFile.path));
      
      if (imageUrl != null) {
        _saveProfile(imageUrl: imageUrl);
      } else {
        setState(() => _isUpdating = false);
      }
    }
  }

  Future<void> _saveProfile({String? imageUrl}) async {
    setState(() => _isUpdating = true);
    
    final chatService = context.read<ChatService>();
    
    final updatedUser = await chatService.updateProfile(
      displayName: _nameController.text.trim(),
      profilePicture: imageUrl ?? _currentUser!.profilePicture,
    );

    if (mounted) {
      setState(() => _isUpdating = false);
      if (updatedUser != null) {
        setState(() => _currentUser = updatedUser);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated successfully'), backgroundColor: Colors.green)
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to update profile'), backgroundColor: Colors.red)
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    
    return Scaffold(
      appBar: AppBar(title: const Text('Profile & Settings')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: Stack(
              children: [
                CircleAvatar(
                  radius: 60,
                  backgroundColor: AppPrimaryColor,
                  backgroundImage: (_currentUser?.profilePicture != null && _currentUser!.profilePicture!.isNotEmpty)
                      ? NetworkImage(_currentUser!.profilePicture!)
                      : null,
                  child: (_currentUser?.profilePicture == null || _currentUser!.profilePicture!.isEmpty)
                      ? const Icon(Icons.person, size: 60, color: Colors.white)
                      : null,
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: CircleAvatar(
                    backgroundColor: AppPrimaryColor,
                    radius: 20,
                    child: IconButton(
                      icon: const Icon(Icons.camera_alt, color: Colors.white, size: 20),
                      onPressed: _updateProfilePic,
                    ),
                  ),
                ),
                if (_isUpdating)
                  const Positioned.fill(child: Center(child: CircularProgressIndicator())),
              ],
            ),
          ),
          const SizedBox(height: 30),

          TextField(
            controller: _nameController,
            decoration: InputDecoration(
              labelText: 'Display Name',
              hintText: 'How you appear in groups',
              prefixIcon: const Icon(Icons.badge_outlined),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
            ),
          ),
          const SizedBox(height: 10),
          ElevatedButton(
            onPressed: () => _saveProfile(),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppPrimaryColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Save Changes', style: TextStyle(color: Colors.white)),
          ),
          
          const SizedBox(height: 40),
          const Divider(),
          
          SwitchListTile(
            title: const Text('Dark Mode'),
            secondary: const Icon(Icons.dark_mode),
            value: themeProvider.isDarkMode,
            onChanged: themeProvider.toggleTheme,
          ),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Log Out'),
            textColor: Theme.of(context).colorScheme.error,
            iconColor: Theme.of(context).colorScheme.error,
            onTap: () async {
              await AuthService().clearUserData();
              if (context.mounted) context.go('/login');
            },
          ),
        ],
      ),
    );
  }
}