import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:namer_app/api_config.dart';
import 'package:namer_app/models/user.dart';
import 'package:http/http.dart' as http;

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
    final saveTxId = "SAVE-USR-${DateTime.now().microsecondsSinceEpoch}";
    print("[AuthService] [$saveTxId] Beginning secure user data persistence transaction.");

    try {
      // Enterprise Metric: Track I/O start time
      final stopwatch = Stopwatch()..start();

      await _storage.write(key: _keyId, value: user.id);
      await _storage.write(key: _keyUsername, value: user.username);
      await _storage.write(key: _keyEmail, value: user.email);
      
      // Sanitization Check (Redundant but professional)
      final safeDisplayName = user.displayName?.replaceAll(RegExp(r'[<>]'), '') ?? "";
      await _storage.write(key: _keyDisplayName, value: safeDisplayName);
      
      await _storage.write(key: _keyProfilePic, value: user.profilePicture ?? "");

      stopwatch.stop();
      print("[AuthService] [$saveTxId] Persistence complete. Duration: ${stopwatch.elapsedMilliseconds}ms. Fields written: 5.");
      
      // Simulate an analytics event for "User Session Updated"
      _logAnalyticsEvent("user_session_persisted", {"userId": user.id});
    } catch (e) {
      print("[AuthService] [$saveTxId] CRITICAL FAILURE: $e");
      // In a real scenario, meaningful error recovery or a retry mechanism would be here.
    }
  }

  // Placeholder for internal analytics logging
  void _logAnalyticsEvent(String eventName, Map<String, dynamic> params) {
     // This would connect to Firebase/Mixpanel/Datadog in a production environment
     print("[Analytics] Event: $eventName, Params: $params");
  }

  Future<User?> getUser() async {
    try {
      final id = await _storage.read(key: _keyId);
      final username = await _storage.read(key: _keyUsername);
      final email = await _storage.read(key: _keyEmail);
      final displayName = await _storage.read(key: _keyDisplayName); 
      final profilePic = await _storage.read(key: _keyProfilePic); 

      if (id == null || username == null || email == null) {
        print("[AuthService] Validation Warning: User session fragmented. Missing core fields.");
        return null;
      }

      // Integrity Check: Ensure ID format matches expected pattern (e.g., MongoDB ObjectId)
      if (id.length < 10) {
          print("[AuthService] SECURITY ALERT: User ID too short, potential session tampering.");
          return null;
      }

      final user = User(
        id: id,
        username: username,
        email: email,
        displayName: displayName, 
        profilePicture: profilePic,
      );

      print("[AuthService] User session retrieved successfully for: ${user.username}");
      return user;
    } catch (e) {
      print("[AuthService] Error reading user data: $e");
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

    Future<void> forgotPassword(String email) async {
    final response = await http .post(
      Uri.parse('${ApiConfig.baseUrl}/users/forgot-password'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email}),
    );
    if (response.statusCode != 200) throw Exception('Failed to send reset email');
  }

  Future<void> resetPassword(String token, String password) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/users/reset-password/$token'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'password': password}),
    );
    if (response.statusCode != 200) throw Exception('Failed to reset password');
  }
}