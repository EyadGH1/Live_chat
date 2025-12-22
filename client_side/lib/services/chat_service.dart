import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:http/http.dart' as http;
import '../api_config.dart';
import 'auth_service.dart';
import '../models/chat.dart';

class MessageModel {
  final String id; 
  final String senderId;
  final String text;
  final String timestamp;
  String status;

  MessageModel(
      {required this.id, required this.senderId, required this.text, required this.timestamp, required this.status});

  factory MessageModel.fromJson(Map<String, dynamic> json) {
    return MessageModel(
      id: (json['_id'] ?? '').toString(), 
      senderId: (json['sender'] ?? json['senderId'] ?? '').toString(),
      text: (json['text'] ?? '').toString(),
      status: (json['status'] ?? 'sent').toString(),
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

  List<ChatModel> chats = [];
  List<MessageModel> messages = [];
  String? userId;
  String? userName;
  String? activeChatId;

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


    socket!.on('receive_message', (data) {
      final newMessage = MessageModel.fromJson(data);
      
      if (data['chatId'] == activeChatId) {
        messages.insert(0, newMessage);
        
        if (newMessage.senderId != userId) {
          markAsSeen(data['chatId']);
        }
        
        messages = List.from(messages); 
        notifyListeners();
      }
    });

    socket!.on('receive_message_global', (data) {
      final String incomingChatId = data['chatId'];
      final index = chats.indexWhere((c) => c.id == incomingChatId);
      
      if (index != -1) {

        chats[index].lastMessage = LastMessage(
          id: data['_id'],
          text: data['text'],
          sender: data['sender'],
          status: data['status'] ?? 'sent',
          createdAt: DateTime.parse(data['createdAt']),
        );
        
        if (data['sender'].toString() != userId) {
          chats[index].unreadCount += 1;
        }
        
        final chatToMove = chats.removeAt(index);
        chats.insert(0, chatToMove);
        
        notifyListeners();
      }
    });

    socket!.on('user_typing_global', (data) {
      final String incomingChatId = data['chatId'];
      final bool isTyping = data['isTyping'];
      final index = chats.indexWhere((c) => c.id == incomingChatId);
      
      if (index != -1) {
        chats[index].isTyping = isTyping;
        notifyListeners();
      }
    });

    socket!.on('messages_seen_update', (data) {
      final String incomingChatId = data['chatId'];
      
      if (incomingChatId == activeChatId) {
        for (var msg in messages) {
          msg.status = 'seen';
        }
        messages = List.from(messages);
      }

      final chatIndex = chats.indexWhere((c) => c.id == incomingChatId);
      if (chatIndex != -1 && chats[chatIndex].lastMessage != null) {
        chats[chatIndex].lastMessage = LastMessage(
          id: chats[chatIndex].lastMessage!.id,
          text: chats[chatIndex].lastMessage!.text,
          sender: chats[chatIndex].lastMessage!.sender,
          status: 'seen',
          createdAt: chats[chatIndex].lastMessage!.createdAt,
        );
      }
      notifyListeners();
    });

    socket!.on('message_deleted', (data) {
      final String deletedId = data['messageId'];
      messages.removeWhere((m) => m.id == deletedId);
      messages = List.from(messages);
      notifyListeners();
    });

    // Listen for typing updates
    socket!.on('current_draft', (data) {
      otherUserTyping = data['sender'] ?? "";
      otherUserDraft = data['draft'] ?? "";
      notifyListeners();
    });
  }

  void setInitialChats(List<ChatModel> initialChats) {
    chats = initialChats;
    notifyListeners();
  }

  //OIN ROOM: Live connection to a specific chat
  void joinRoom(String chatId) {
    activeChatId = chatId;
    messages.clear(); // Clear old screen data
    socket?.emit('join_room', chatId);
    
    final index = chats.indexWhere((c) => c.id == chatId);
    if (index != -1) {
      chats[index].unreadCount = 0;
    }
    
    notifyListeners();
  }

  void leaveChat() {
    activeChatId = null;
    messages.clear();
    otherUserTyping = "";
    otherUserDraft = "";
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

        messages = history.map((m) => MessageModel.fromJson(m)).toList();
        
        markAsSeen(chatId);
        
        notifyListeners();
        print("✅ Successfully loaded ${messages.length} messages");
      }
    } catch (e) {
      print("❌ Error fetching history: $e");
    }
  }

  Future<void> updateChatStatus(String chatId, Map<String, dynamic> data) async {
    try {
      final response = await http.patch(
        Uri.parse('${ApiConfig.baseUrl}/chats/$chatId/status'),
        body: jsonEncode(data),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final index = chats.indexWhere((c) => c.id == chatId);
        if (index != -1) {
          if (data.containsKey('isFavorite')) chats[index].isFavorite = data['isFavorite'];
          if (data.containsKey('isArchived')) chats[index].isArchived = data['isArchived'];
          
          chats.sort((a, b) {
            if (a.isFavorite && !b.isFavorite) return -1;
            if (!a.isFavorite && b.isFavorite) return 1;
            
            DateTime dateA = a.lastMessage?.createdAt ?? DateTime(2000);
            DateTime dateB = b.lastMessage?.createdAt ?? DateTime(2000);
            return dateB.compareTo(dateA);
          });
          notifyListeners();
        }
      }
    } catch (e) {
      print("Error updating chat status: $e");
    }
  }

  Future<void> deleteChat(String chatId) async {
    try {
      final response = await http.delete(Uri.parse('${ApiConfig.baseUrl}/chats/$chatId'));
      if (response.statusCode == 200) {
        chats.removeWhere((c) => c.id == chatId);
        notifyListeners();
      }
    } catch (e) {
      print("Error deleting chat: $e");
    }
  }

  Future<void> deleteMessage(String messageId, String chatId) async {
    try {
      final response = await http.delete(
        Uri.parse('${ApiConfig.baseUrl}/messages/$messageId'),
      );

      if (response.statusCode == 200) {
        socket?.emit('delete_message', {
          'chatId': chatId,
          'messageId': messageId,
        });
      }
    } catch (e) {
      print("❌ Error deleting message: $e");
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
      'senderId': userId,
      'draft': text,
    });
  }

  void markAsSeen(String chatId) {
    if (socket != null && userId != null && activeChatId == chatId) {
      socket!.emit('mark_as_seen', {
        'chatId': chatId,
        'userId': userId,
      });
    }
  }
}