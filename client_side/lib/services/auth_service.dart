import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:namer_app/models/user.dart';

class AuthService {
  static const _storage = FlutterSecureStorage(
    webOptions: WebOptions(
      dbName: 'LCH_Storage',
      publicKey: 'LCH_Key',
    ),
  );

  static const String _keyId = 'user_id';
  static const String _keyUsername = 'username';
  static const String _keyEmail = 'email';
  static const String _keyDisplayName = 'display_name'; 
  static const String _keyProfilePic = 'profile_picture'; 

  Future<void> saveUser(User user) async {
    try {
      await _storage.write(key: _keyId, value: user.id);
      await _storage.write(key: _keyUsername, value: user.username);
      await _storage.write(key: _keyEmail, value: user.email);
      // ✨ Guardamos lo nuevo:
      await _storage.write(key: _keyDisplayName, value: user.displayName ?? "");
      await _storage.write(key: _keyProfilePic, value: user.profilePicture ?? "");
    } catch (e) {
      print("Error saving user data: $e");
    }
  }

  Future<User?> getUser() async {
    try {
      final id = await _storage.read(key: _keyId);
      final username = await _storage.read(key: _keyUsername);
      final email = await _storage.read(key: _keyEmail);
      final displayName = await _storage.read(key: _keyDisplayName); 
      final profilePic = await _storage.read(key: _keyProfilePic); 

      if (id == null || username == null || email == null) {
        return null;
      }

      return User(
        id: id,
        username: username,
        email: email,
        displayName: displayName, 
        profilePicture: profilePic,
      );
    } catch (e) {
      print("Error reading user data: $e");
      return null;
    }
  }

  Future<String?> getUserId() async {
    return await _storage.read(key: _keyId);
  }

  Future<bool> isLoggedIn() async {
    final id = await _storage.read(key: _keyId);
    return id != null;
  }

  Future<void> clearUserData() async {
    await _storage.deleteAll();
  }
}