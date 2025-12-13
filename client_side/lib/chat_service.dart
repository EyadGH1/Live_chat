import 'dart:async'; // Required for Timer
import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'dart:io' show Platform;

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
  final String chat;
  final String sender;
  final String text;
  final String timestamp;

  Message({
    required this.chat,
    required this.sender,
    required this.text,
    required this.timestamp
  });
}

// SERVICE: CHAT LOGIC
class ChatService extends ChangeNotifier {

static String get serverUrl {
  if (kIsWeb) {

    return 'http://localhost:3000';

  }else if (Platform.isAndroid || Platform.isIOS) {

    return 'http://10.0.2.2:3000';

  } else if (Platform.isLinux || Platform.isWindows || Platform.isMacOS) {

    return 'http://172.16.2.121:3000'; // REPLACE with your machine IP

  } else {
    return 'http://localhost:3000';
  }
}

final url = serverUrl;

  IO.Socket? socket;
  String? currentRoom;
  List<Message> messages = [];

  // Generate a random username for this session
  String userName = '693ac8942e27d7506ac91093';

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
          chat: data['chat'],
          sender: data['sender'],
          text: data['text'],
          timestamp: data['timestamp']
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
          chat: roomName,
          sender: 'System',
          text: 'Joined $roomName',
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
        'text': text,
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
