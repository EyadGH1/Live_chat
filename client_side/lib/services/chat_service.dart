import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:namer_app/models/message.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:http/http.dart' as http;
import '../api_config.dart';
import 'auth_service.dart';
import '../models/chat.dart';
import 'dart:async';

class ChatService extends ChangeNotifier {
  IO.Socket? socket;
  final AuthService _authService = AuthService();

  List<ChatModel> chats = [];
  List<MessageModel> messages = [];
  String? userId;
  String? userName;
  String? activeChatId;

  Map<String, Map<String, String>> typingUsers = {};
  Map<String, bool> userPresence = {};

  bool isLoading = false;
  bool hasMore = true;
  final int _limit = 20;

  Future<void> init() async {
  final user = await _authService.getUser();
  if (user != null) {
      userId = user.id;
      userName = user.username;
  }

    socket = IO.io(
        ApiConfig.baseUrl,
        IO.OptionBuilder()
            .setTransports(['websocket', 'polling'])
            .setQuery({'userId': userId})
            .enableAutoConnect()
            .build());

    socket!.onConnect((_) => print('Connected to Socket Server'));

    socket!.on('receive_message', (data) {
      final newMessage = MessageModel.fromJson(data);
      if (data['chatId'] == activeChatId) {
        messages.insert(0, newMessage);
        if (newMessage.senderId != userId) {
          markAsSeen(data['chatId']);
        }
        messages = List.from(messages);
        Future.microtask(() => notifyListeners());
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

        if (data['sender'].toString() != userId) {
          chats[index].unreadCount += 1;
        }

        final chatToMove = chats.removeAt(index);
        chats.insert(0, chatToMove);

        Future.microtask(() => notifyListeners());
      }
    });

    socket!.on('current_draft', (data) {
      final String typingId = data['senderId'] ?? "";
      final String typingName = data['sender'] ?? "User";
      final String draft = data['draft'] ?? "";

      if (typingId.isEmpty || typingId == userId) return;

      if (draft.isEmpty) {
        typingUsers.remove(typingId);
      } else {
        typingUsers[typingId] = {
          'name': typingName,
          'draft': draft,
        };
      }
      Future.microtask(() => notifyListeners());
    });

    socket!.on('initial_typing_state', (data) {
      if (data is Map) {
        data.forEach((userIdKey, typingData) {
          if (userIdKey != userId && typingData is Map) {
            typingUsers[userIdKey.toString()] = {
              'name': typingData['sender']?.toString() ?? 'User',
              'draft': typingData['draft']?.toString() ?? '',
            };
          }
        });
        Future.microtask(() => notifyListeners());
      }
    });

    socket!.on('user_status_update', (data) {
      final String uId = data['userId'];
      final bool isOnline = data['isOnline'];
      userPresence[uId] = isOnline;
      notifyListeners();
    });

    socket!.on('room_presence', (data) {
      if (data is Map) {
        data.forEach((uId, isOnline) {
          userPresence[uId.toString()] = isOnline;
        });
        notifyListeners();
      }
    });

    socket!.on('user_typing_global', (data) {
      final String incomingChatId = data['chatId'];
      final bool isTyping = data['isTyping'];
      final index = chats.indexWhere((c) => c.id == incomingChatId);
      if (index != -1) {
        chats[index].isTyping = isTyping;
        Future.microtask(() => notifyListeners());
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
      Future.microtask(() => notifyListeners());
    });

    socket!.on('message_deleted', (data) {
      final String deletedId = data['messageId'];
      messages.removeWhere((m) => m.id == deletedId);
      messages = List.from(messages);
      Future.microtask(() => notifyListeners());
    });

    socket!.on('current_draft', (data) {
      otherUserTyping = data['sender'] ?? "";
      otherUserDraft = data['draft'] ?? "";
      Future.microtask(() => notifyListeners());
    });
  }

  void setInitialChats(List<ChatModel> initialChats) {
    chats = initialChats;
    notifyListeners();
  }

  void joinRoom(String chatId) {
    activeChatId = chatId;
    messages.clear();
    typingUsers.clear();
    hasMore = true;
    socket?.emit('join_room', chatId);

    final index = chats.indexWhere((c) => c.id == chatId);
    if (index != -1) {
      chats[index].unreadCount = 0;
    }

    Future.microtask(() => notifyListeners());
  }

  void leaveChat() {
    activeChatId = null;
    messages.clear();
    typingUsers.clear();
    Future.microtask(() => notifyListeners());
  }

  Future<void> updateChatStatus(
      String chatId, Map<String, dynamic> data) async {
    try {
      final response = await http.patch(
        Uri.parse('${ApiConfig.baseUrl}/chats/$chatId/status'),
        body: jsonEncode({
          ...data,
          'userId': userId,
        }),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final index = chats.indexWhere((c) => c.id == chatId);
        if (index != -1) {
          if (data.containsKey('isFavorite'))
            chats[index].isFavorite = data['isFavorite'];
          if (data.containsKey('isArchived'))
            chats[index].isArchived = data['isArchived'];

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

  Future<void> fetchMessages(String chatId, {bool isLoadMore = false}) async {
    if (isLoading || (!hasMore && isLoadMore)) return;
    isLoading = true;
    notifyListeners();
    try {
      String url = '${ApiConfig.baseUrl}/messages/paginated/$chatId?limit=$_limit';

      if (isLoadMore && messages.isNotEmpty) {
        final lastTimestamp = messages.last.rawTimestamp;
        url += '&before=$lastTimestamp';
      }
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final List<dynamic> history = jsonDecode(response.body);
        final List<MessageModel> newMessages =
            history.map((m) => MessageModel.fromJson(m)).toList();

        if (isLoadMore) {
          messages.addAll(newMessages);
        } else {
          messages = newMessages;
        }

        hasMore = newMessages.length == _limit;
        if (!isLoadMore) markAsSeen(chatId);
      }
    } catch (e) {
      print("Pagination Error: $e");
    } finally {
      isLoading = false;
      Future.microtask(() => notifyListeners());
    }
  }

  Future<void> updateChatStatus(
      String chatId, Map<String, dynamic> data) async {
  Future<void> deleteChat(String chatId) async {
    try {
      final response = await http.delete(
        Uri.parse('${ApiConfig.baseUrl}/chats/$chatId'),
        body: jsonEncode({
          "userId": userId
        }),
        headers: {'Content-Type': 'application/json'},
      );
      if (response.statusCode == 200) {
        final index = chats.indexWhere((c) => c.id == chatId);
        if (index != -1) {
          if (data.containsKey('isFavorite'))
            chats[index].isFavorite = data['isFavorite'];
          if (data.containsKey('isArchived'))
            chats[index].isArchived = data['isArchived'];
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
      final response =
          await http.delete(Uri.parse('${ApiConfig.baseUrl}/chats/$chatId'));
      if (response.statusCode == 200) {
        chats.removeWhere((c) => c.id == chatId);
        notifyListeners();
      }
    } catch (e) {
      print("Error deleting chat: $e");
    }
  }

  void sendMessage(String chatId, String text) {
    if (socket == null || userId == null) return;

    final messageData = {
      'chatId': chatId,
      'senderId': userId,
      'text': text,
    };

    socket!.emit('send_message', messageData);
  }

  void deleteMessage(String messageId, String chatId) async {
    try {
      final response = await http
          .delete(Uri.parse('${ApiConfig.baseUrl}/messages/$messageId'));
      if (response.statusCode == 200) {
        socket?.emit(
            'delete_message', {'chatId': chatId, 'messageId': messageId});
      }
    } catch (e) {
      print("Error deleting message: $e");
    }
  }

  void sendMessage(String chatId, String text) {
    if (socket == null || userId == null) return;
    final messageData = {'chatId': chatId, 'senderId': userId, 'text': text};
    socket!.emit('send_message', messageData);
  }

  Timer? _typingTimer;
  void sendTypingUpdate(String chatId, String text) {
    if (_typingTimer?.isActive ?? false) _typingTimer!.cancel();

    _typingTimer = Timer(const Duration(milliseconds: 150), () {
      socket?.emit('typing_update', {
        'room': chatId,
        'sender': userName,
        'senderId': userId,
        'draft': text,
      });
    });
  }

  void markAsSeen(String chatId) {
    if (socket != null && userId != null && activeChatId == chatId) {
      socket!.emit('mark_as_seen', {'chatId': chatId, 'userId': userId});
    }
  }

  //authintication

  Future<void> forgotPassword(String email) async {
    // Merged with your ApiConfig.baseUrl for consistency
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/users/forgot-password'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email}),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to send reset password email');
    }
  }

  Future<void> resetPassword(String token, String password) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/users/reset-password/$token'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'password': password}),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to reset password');
    }
  }
}

  int get typingCount => typingUsers.length;
}
