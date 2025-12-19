import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:namer_app/api_config.dart';
import 'package:namer_app/models/chat.dart';
import 'package:namer_app/services/auth_service.dart';

class HomepageService {
  Future<List<ChatModel>> getUserChats() async {
    try {
      final authService = AuthService();
      final userData = await authService.getUserData();
      final userId = userData['id'];

      //print(userId);

      if (userId == null) {
        throw Exception('User not logged in');
      }

      final url = Uri.parse('${ApiConfig.baseUrl}/chats/$userId');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final List<dynamic> jsonList = jsonDecode(response.body);
        return jsonList.map((json) => ChatModel.fromJson(json)).toList();
      } else {
        throw Exception('Failed to load chats: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error fetching chats: $e');
    }
  }
}