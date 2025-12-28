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
      final user = await _authService.getUser();
      if(user == null){
        throw Exception("User session not found");
      }
      final userId = user.id;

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

  /// 5. JOIN GROUP
  Future<void> joinGroup(String joinCode) async {
    try {
      final user = await _authService.getUser();
      if(user == null){
        throw Exception("User session not found");
      }
      
      final url = Uri.parse('${ApiConfig.baseUrl}/chats/join_group');

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'userId': user.id,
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