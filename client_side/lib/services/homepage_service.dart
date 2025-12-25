import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:namer_app/api_config.dart';
import 'package:namer_app/models/chat.dart';
import 'package:namer_app/services/auth_service.dart';

class HomepageService {
  final AuthService _authService = AuthService();

  /// 1. FETCH ACTIVE CHATS
  Future<List<ChatModel>> getUserChats() async {
    try {
      final userData = await _authService.getUserData();
      final userId = userData['id'];

      if (userId == null) throw Exception('User session not found');

      final url = Uri.parse('${ApiConfig.baseUrl}/chats/$userId');

      print(url);

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final List<dynamic> jsonList = jsonDecode(response.body);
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

  /// 2. EXACT USER SEARCH 
  Future<dynamic> searchUserExact(String username) async {
    try {
      final url = Uri.parse('${ApiConfig.baseUrl}/users/search?username=$username');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } 
      return null; 
    } catch (e) {
      print("Search service error: $e");
      return null;
    }
  }

  /// 3. GLOBAL SEARCH (Discovery)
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

  /// 4. GET OR CREATE DIRECT CHAT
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
        return data['_id'];
      } else {
        throw Exception('Could not initialize chat');
      }
    } catch (e) {
      throw Exception('Handshake error: $e');
    }
  }

  /// 5. JOIN GROUP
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