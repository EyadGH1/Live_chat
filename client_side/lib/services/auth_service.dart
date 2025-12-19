import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthService {
  static const _storage = FlutterSecureStorage();
  
  static const String _keyId = 'user_id';
  static const String _keyUsername = 'username';
  static const String _keyEmail = 'email';

  // Save user data
  Future<void> saveUserData({
    required String id,
    required String username,
    required String email,
  }) async {
    await _storage.write(key: _keyId, value: id);
    await _storage.write(key: _keyUsername, value: username);
    await _storage.write(key: _keyEmail, value: email);
  }

  // Get user data
  Future<Map<String, String?>> getUserData() async {
    final id = await _storage.read(key: _keyId);
    final username = await _storage.read(key: _keyUsername);
    final email = await _storage.read(key: _keyEmail);
    
    return {
      'id': id,
      'username': username,
      'email': email,
    };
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