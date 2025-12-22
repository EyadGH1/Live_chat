import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthService {
  // Add WebOptions to prevent the "Infinite Hang" on Chrome
  static const _storage = FlutterSecureStorage(
    webOptions: WebOptions(
      dbName: 'LCH_Storage',
      publicKey: 'LCH_Key',
    ),
  );

  static const String _keyId = 'user_id';
  static const String _keyUsername = 'username';
  static const String _keyEmail = 'email';

  // Save user data
  Future<void> saveUserData({
    required String id,
    required String username,
    required String email,
  }) async {
    try {
      await _storage.write(key: _keyId, value: id);
      await _storage.write(key: _keyUsername, value: username);
      await _storage.write(key: _keyEmail, value: email);
    } catch (e) {
      print("Error saving user data: $e");
    }
  }

  // Get user data
  Future<Map<String, String?>> getUserData() async {
    try {
      // These reads will no longer hang with WebOptions added above
      final id = await _storage.read(key: _keyId);
      final username = await _storage.read(key: _keyUsername);
      final email = await _storage.read(key: _keyEmail);

      return {
        'id': id,
        'username': username,
        'email': email,
      };
    } catch (e) {
      print("Error reading user data: $e");
      return {'id': null, 'username': null, 'email': null};
    }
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
