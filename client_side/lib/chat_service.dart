import 'dart:async'; // Required for Timer
import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:flutter/foundation.dart' show kIsWeb;

// UTILITY: DEBOUNCER (Included here to prevent missing file errors)
class Debouncer {
  final int milliseconds;
  Timer? _timer;

  Debouncer({required this.milliseconds});

  void run(VoidCallback action) {
    _timer?.cancel();
    _timer = Timer(Duration(milliseconds: milliseconds), action);
  }

  void dispose() {
    _timer?.cancel();
  }
}

// MODEL: MESSAGE
class Message {
  final String sender;
  final String message;
  final String timestamp;

  Message({
    required this.sender,
    required this.message,
    required this.timestamp,
  });
}

// SERVICE: CHAT LOGIC
class ChatService extends ChangeNotifier {
  // Automatically select the correct URL
  static final String serverUrl = kIsWeb
      ? 'http://localhost:3000'
      : 'http://10.0.2.2:3000';

  IO.Socket? socket;
  String? currentRoom;
  List<Message> messages = [];

  // Generate a random username for this session
  String userName = 'User_${DateTime.now().millisecond}';

  // LIVE TYPING STATE
  String otherUserDraft = '';
  String otherUserTyping = ''; // The name of the person typing
  final Debouncer _typingDebouncer = Debouncer(milliseconds: 100);

  // 1. CONNECT
  void connect() {
    socket = IO.io(
      serverUrl,
      IO.OptionBuilder().setTransports(['websocket']) // Required for Flutter
      .build(),
    );

    socket?.onConnect((_) {
      print('✅ Connected to Server');
      notifyListeners();
    });

    socket?.onDisconnect((_) {
      print('❌ Disconnected');
      notifyListeners();
    });

    // 2. LISTEN FOR MESSAGES
    socket?.on('receive_message', (data) {
      messages.add(
        Message(
          sender: data['sender'],
          message: data['message'],
          timestamp: data['timestamp'],
        ),
      );
      // If we receive a message, clear the "typing" indicator immediately
      otherUserDraft = '';
      otherUserTyping = '';
      notifyListeners();
    });

    // 3. LISTEN FOR LIVE TYPING (The Feature you want)
    socket?.on('current_draft', (data) {
      otherUserDraft = data['draft'] ?? '';
      otherUserTyping = data['sender'] ?? '';
      notifyListeners();

      // Auto-clear after inactivity if draft is empty
      if (otherUserDraft.isEmpty) {
        Future.delayed(const Duration(milliseconds: 500), () {
          if (otherUserDraft.isEmpty) {
            otherUserTyping = '';
            notifyListeners();
          }
        });
      }
    });

    socket?.on('room_joined', (roomName) {
      currentRoom = roomName;
      messages.clear();
      messages.add(
        Message(
          sender: 'System',
          message: 'Joined $roomName',
          timestamp: 'Now',
        ),
      );
      notifyListeners();
    });
  }

  // 4. JOIN ROOM
  void joinRoom(String room) {
    if (socket?.connected == true) {
      socket?.emit('join_room', room);
    }
  }

  // 5. SEND MESSAGE
  void sendMessage(String text) {
    if (currentRoom != null && socket?.connected == true) {
      socket?.emit('send_message', {
        'room': currentRoom,
        'sender': userName,
        'message': text,
      });
      // Clear the "typing" status for others immediately after sending
      sendTypingUpdate('');
    }
  }

  // 6. SEND TYPING UPDATE (Debounced)
  void sendTypingUpdate(String text) {
    if (currentRoom != null && socket?.connected == true) {
      _typingDebouncer.run(() {
        socket?.emit('typing_update', {
          'room': currentRoom,
          'sender': userName,
          'draft': text,
        });
      });
    }
  }

  @override
  void dispose() {
    _typingDebouncer.dispose();
    socket?.dispose();
    super.dispose();
  }
}
