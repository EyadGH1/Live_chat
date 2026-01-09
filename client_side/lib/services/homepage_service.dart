import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:namer_app/api_config.dart';
import 'package:namer_app/models/chat.dart';
import 'package:namer_app/services/auth_service.dart';

class HomepageService {
  final AuthService _authService = AuthService();

  Future<List<ChatModel>> getUserChats() async {
    try {
      final user = await _authService.getUser();
      if (user == null) {
        throw Exception("User session not found");
      }
      final userId = user.id;

      final url = Uri.parse('${ApiConfig.baseUrl}/chats/$userId');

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
}
