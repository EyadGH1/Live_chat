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

  // Save user data from User model
  Future<void> saveUser(User user) async {
    try {
      await _storage.write(key: _keyId, value: user.id);
      await _storage.write(key: _keyUsername, value: user.username);
      await _storage.write(key: _keyEmail, value: user.email);
    } catch (e) {
      print("Error saving user data: $e");
    }
  }

  // Get user as User object
  Future<User?> getUser() async {
    try {
      final id = await _storage.read(key: _keyId);
      final username = await _storage.read(key: _keyUsername);
      final email = await _storage.read(key: _keyEmail);

      if (id == null || username == null || email == null) {
        return null;
      }

      return User(
        id: id,
        username: username,
        email: email,
      );
    } catch (e) {
      print("Error reading user data: $e");
      return null;
    }
  }

  // Get just the user ID (common use case)
  Future<String?> getUserId() async {
    return await _storage.read(key: _keyId);
  }

  // Check if logged in
  Future<bool> isLoggedIn() async {
    final id = await _storage.read(key: _keyId);
    return id != null;
  }

  // Clear user data
  Future<void> clearUserData() async {
    await _storage.deleteAll();
  }
}