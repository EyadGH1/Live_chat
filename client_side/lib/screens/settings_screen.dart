import 'package:flutter/material.dart';
import 'package:namer_app/services/contact_provider.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../theme/theme_provider.dart';
import '../services/auth_service.dart';
import '../services/chat_service.dart';
import '../models/user.dart';
import '../theme/app_colors.dart';

// IMPORTANT: Removed 'import dart:io' to prevent Chrome crashes.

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
    // ImagePicker handles the platform-specific picking internally.
    final XFile? pickedFile =
        await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      if (mounted) setState(() => _isUpdating = true);

      final chatService = context.read<ChatService>();

      // Pass pickedFile directly. ChatService now handles Web vs Mobile logic.
      final imageUrl = await chatService.uploadImage(pickedFile);

      if (imageUrl != null) {
        // imageUrl is the secure_url returned from your Cloudinary backend.
        _saveProfile(imageUrl: imageUrl);
      } else {
        if (mounted) {
          setState(() => _isUpdating = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text("Upload failed. Verify server is running.")),
          );
        }
      }
    }
  }

  Future<void> _saveProfile({String? imageUrl}) async {
    if (mounted) setState(() => _isUpdating = true);

    final chatService = context.read<ChatService>();

    // Send the new URL (or keep the old one) to your MongoDB updateProfile route.
    final updatedUser = await chatService.updateProfile(
      displayName: _nameController.text.trim(),
      profilePicture: imageUrl ?? _currentUser?.profilePicture,
    );

    if (mounted) {
      setState(() => _isUpdating = false);
      if (updatedUser != null) {
        setState(() => _currentUser = updatedUser);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile updated successfully'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to update profile data'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();

    return Scaffold(
      appBar: AppBar(
        // FIXED: Using Expanded here prevents the 26px RenderFlex overflow.
        title: const Row(
          children: [
            Icon(Icons.settings),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Profile & Settings',
                overflow:
                    TextOverflow.ellipsis, // Adds '...' if text is too wide.
              ),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: Stack(
              children: [
                CircleAvatar(
                  radius: 60,
                  backgroundColor: AppPrimaryColor,
                  backgroundImage: (_currentUser?.profilePicture != null &&
                          _currentUser!.profilePicture!.isNotEmpty)
                      ? NetworkImage(_currentUser!.profilePicture!)
                      : null,
                  child: (_currentUser?.profilePicture == null ||
                          _currentUser!.profilePicture!.isEmpty)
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
                      icon: const Icon(Icons.camera_alt,
                          color: Colors.white, size: 20),
                      onPressed: _updateProfilePic,
                    ),
                  ),
                ),
                if (_isUpdating)
                  const Positioned.fill(
                    child: Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 30),
          TextField(
            controller: _nameController,
            decoration: InputDecoration(
              labelText: 'Display Name',
              hintText: 'How you appear in chats',
              prefixIcon: const Icon(Icons.badge_outlined),
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _isUpdating ? null : () => _saveProfile(),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppPrimaryColor,
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: _isUpdating
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2))
                : const Text('Save Changes',
                    style: TextStyle(color: Colors.white)),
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
              context.read<ChatService>().logout();
              context.read<ContactProvider>().logout();
              await AuthService().clearUserData();
              if (mounted) {
                context.go('/login');
              }
            },
          ),
        ],
      ),
    );
  }
}
