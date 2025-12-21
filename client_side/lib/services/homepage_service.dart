import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:namer_app/api_config.dart';
import 'package:namer_app/models/chat.dart'; // Ensure this points to your new model
import 'package:namer_app/services/auth_service.dart';

class HomepageService {
  final AuthService _authService = AuthService();

  /// 1. FETCH ACTIVE CHATS (For the Home Screen List)
  /// Uses the new Hybrid logic: pulls chats referenced in the User document.
  Future<List<ChatModel>> getUserChats() async {
    try {
      print("Step 1: Fetching user data...");
      final userData = await _authService.getUserData();
      final userId = userData['id'];
      print("Step 2: User ID found: $userId");

      if (userId == null) throw Exception('User session not found');

      final url = Uri.parse('${ApiConfig.baseUrl}/chats/$userId');
      print("Step 3: Calling URL: $url");
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final List<dynamic> jsonList = jsonDecode(response.body);

        // FIX: Pass currentUserId to the fromJson factory
        return jsonList
            .map((json) => ChatModel.fromJson(json, currentUserId: userId))
            .toList();
      } else {
        final errorBody = jsonDecode(response.body);
        throw Exception(errorBody['error'] ?? 'Failed to load chats');
      }
    } catch (e) {
      throw Exception('Connection error: $e');
    }
  }

  /// 2. GLOBAL SEARCH (For Discovery)
  Future<List<dynamic>> searchGlobal(String query, String currentUserId) async {
    try {
      final url = Uri.parse(
          '${ApiConfig.baseUrl}/chats/search?query=$query&currentUserId=$currentUserId');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Search failed');
      }
    } catch (e) {
      throw Exception('Search error: $e');
    }
  }

  /// 3. GET OR CREATE DIRECT CHAT (The DM Handshake)
  Future<String> getOrCreateChat(String recipientId) async {
    try {
      final userData = await _authService.getUserData();
      final url = Uri.parse('${ApiConfig.baseUrl}/chats/direct');

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'currentUserId': userData['id'],
          'recipientId': recipientId,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['_id']; // Return the specific Chat ID
      } else {
        throw Exception('Could not initialize chat');
      }
    } catch (e) {
      throw Exception('Handshake error: $e');
    }
  }

  /// 4. JOIN GROUP (Using Join Code)
  Future<void> joinGroup(String joinCode) async {
    try {
      final userData = await _authService.getUserData();
      final url = Uri.parse('${ApiConfig.baseUrl}/chats/join_group');

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'userId': userData['id'],
          'joinCode': joinCode,
        }),
      );

      if (response.statusCode != 200) {
        final data = jsonDecode(response.body);
        throw Exception(data['error'] ?? 'Failed to join group');
      }
    } catch (e) {
      throw Exception('Join error: $e');
    }
  }
}
