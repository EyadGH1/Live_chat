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