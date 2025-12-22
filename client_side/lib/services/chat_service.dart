import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:http/http.dart' as http;
import '../api_config.dart';
import 'auth_service.dart';

class MessageModel {
  final String senderId;
  final String text;
  final String timestamp;

  MessageModel(
      {required this.senderId, required this.text, required this.timestamp});

  factory MessageModel.fromJson(Map<String, dynamic> json) {
    return MessageModel(
      // Priority 1: 'sender' (from your DB), Priority 2: 'senderId' (from socket)
      senderId: (json['sender'] ?? json['senderId'] ?? '').toString(),
      text: (json['text'] ?? '').toString(),
      timestamp: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
              .toLocal()
              .toString()
              .substring(11, 16)
          : (json['timestamp'] ?? ''),
    );
  }
}

class ChatService extends ChangeNotifier {
  IO.Socket? socket;
  final AuthService _authService = AuthService();

  List<MessageModel> messages = [];
  String? userId;
  String? userName;

  String otherUserTyping = "";
  String otherUserDraft = "";

  // INITIALIZE: Get user data and connect socket
  Future<void> init() async {
    final userData = await _authService.getUserData();
    userId = userData['id'];
    userName = userData['username'];

    if (userId == null) return;

    socket = IO.io(
        ApiConfig.baseUrl,
        IO.OptionBuilder()
            .setTransports(['websocket', 'polling'])
            .setQuery({'userId': userId})
            .enableAutoConnect()
            .build());

    socket!.onConnect((_) => print('✅ Connected to Socket Server'));

    // Listen for live messages
    socket!.on('receive_message', (data) {
      messages.insert(0, MessageModel.fromJson(data));
      notifyListeners();
    });

    // Listen for typing updates
    socket!.on('current_draft', (data) {
      otherUserTyping = data['sender'] ?? "";
      otherUserDraft = data['draft'] ?? "";
      notifyListeners();
    });
  }

  //OIN ROOM: Live connection to a specific chat
  void joinRoom(String chatId) {
    messages.clear(); // Clear old screen data
    socket?.emit('join_room', chatId);
    notifyListeners();
  }

  //FETCH HISTORY: Load saved messages from MongoDB
  Future<void> fetchMessageHistory(String chatId) async {
    try {
      // Matches the app.use('/api/messages', ...) defined in Node.js
      final response =
          await http.get(Uri.parse('${ApiConfig.baseUrl}/messages/$chatId'));

      if (response.statusCode == 200) {
        final List<dynamic> history = jsonDecode(response.body);

        // Update the local list and notify the UI to refresh
        messages = history.map((m) => MessageModel.fromJson(m)).toList();
        notifyListeners();
        print("✅ Successfully loaded ${messages.length} messages");
      }
    } catch (e) {
      print("❌ Error fetching history: $e");
    }
  }

  // Emit to socket (Backend handles the DB save)
  void sendMessage(String chatId, String text) {
    if (socket == null || userId == null) return;

    final messageData = {
      'chatId': chatId,
      'senderId': userId,
      'text': text,
    };

    socket!.emit('send_message', messageData);
  }

  //  Tell others you are typing
  void sendTypingUpdate(String chatId, String text) {
    socket?.emit('typing_update', {
      'room': chatId,
      'sender': userName,
      'draft': text,
    });
  }
}
