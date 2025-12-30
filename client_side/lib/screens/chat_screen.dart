import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/chat_service.dart';
import '../theme/app_colors.dart';
import '../helpers/chat_widgets.dart';
import '../helpers/live_typing_panel.dart';
import '../models/chat.dart';
import 'add_members_screen.dart'; // Ensure this import is correct

class ChatScreen extends StatefulWidget {
  final String chatId;
  const ChatScreen({super.key, required this.chatId});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  ChatService? _chatService;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final service = context.read<ChatService>();
      service.joinRoom(widget.chatId);
      service.fetchMessages(widget.chatId);
    });
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 20) {
      final service = Provider.of<ChatService>(context, listen: false);
      if (service.hasMore && !service.isLoading) {
        service.fetchMessages(widget.chatId, isLoadMore: true);
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _chatService = Provider.of<ChatService>(context, listen: false);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _chatService?.leaveChat();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _sendMessageAction(ChatService chatService) {
    final text = _messageController.text.trim();
    if (text.isNotEmpty) {
      chatService.sendMessage(widget.chatId, text);
      _messageController.clear();
      chatService.sendTypingUpdate(widget.chatId, "");

      if (_scrollController.hasClients) {
        _scrollController.animateTo(0.0,
            duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
    }
  }

  void _showDeleteDialog(BuildContext context, String messageId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppDarkBackground,
        title: const Text("Delete message?",
            style: TextStyle(color: Colors.white)),
        content: const Text("This message will be deleted for everyone.",
            style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child:
                  const Text("Cancel", style: TextStyle(color: Colors.grey))),
          TextButton(
            onPressed: () {
              context
                  .read<ChatService>()
                  .deleteMessage(messageId, widget.chatId);
              Navigator.pop(context);
            },
            child: const Text("Delete", style: TextStyle(color: AppErrorColor)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final chatService = context.watch<ChatService>();
    final isConnected = chatService.socket?.connected == true;
    final messages = chatService.messages;
    final String myId = chatService.userId ?? '';

    final chat = chatService.chats.firstWhere(
      (c) => c.id == widget.chatId,
      orElse: () {
        return ChatModel(
          id: widget.chatId,
          name: 'Chat',
          isGroup: false,
          members: [],
          isFavorite: false,
          isArchived: false,
        );
      },
    );

    return Scaffold(
      backgroundColor: AppDarkBackground,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.grey[900],
        iconTheme: const IconThemeData(color: Colors.white),
        title: _ChatAppBarTitle(isConnected: isConnected, chat: chat),
        // --- ADD MEMBERS BUTTON ONLY FOR GROUPS ---
        actions: [
          if (chat.isGroup)
            IconButton(
              icon: const Icon(Icons.person_add_alt_1),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => AddMembersScreen(chat: chat),
                  ),
                );
              },
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              reverse: true,
              itemCount: messages.length + (chatService.hasMore ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == messages.length) {
                  return const Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Center(
                        child: CircularProgressIndicator(strokeWidth: 2)),
                  );
                }
                final msg = messages[index];
                final bool isMe = msg.senderId == myId;

                return MessageBubble(
                  isMe: isMe,
                  message: msg.text,
                  time: msg.timestamp,
                  status: msg.status,
                  onLongPress:
                      isMe ? () => _showDeleteDialog(context, msg.id) : null,
                );
              },
            ),
          ),
          LiveTypingPanel(typingUsers: chatService.typingUsers),
          _ChatInputBar(
            controller: _messageController,
            onChanged: (text) =>
                chatService.sendTypingUpdate(widget.chatId, text),
            onSend: () => _sendMessageAction(chatService),
          ),
        ],
      ),
    );
  }
}

// --- APP BAR TITLE WIDGET ---

class _ChatAppBarTitle extends StatelessWidget {
  final bool isConnected;
  final ChatModel chat;
  const _ChatAppBarTitle({required this.isConnected, required this.chat});

  @override
  Widget build(BuildContext context) {
    final chatService = context.watch<ChatService>();
    final partner = chat.getChatPartner(chatService.userId ?? '');

    final bool isPartnerOnline =
        partner != null && (chatService.userPresence[partner.id] ?? false);
    final bool isConnecting = !isConnected;

    String statusText = isConnecting
        ? 'Connecting...'
        : (isPartnerOnline ? 'Online' : 'Offline');
    Color statusColor = isConnecting
        ? AppErrorColor
        : (isPartnerOnline ? AppSuccessColor : Colors.grey);

    return Row(
      children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: AppPrimaryColor,
          child: Text(
            chat.name.isNotEmpty ? chat.name[0].toUpperCase() : '?',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              chat.name,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold),
            ),
            Row(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: statusColor,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  statusText,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

// --- INPUT BAR WIDGET ---

class _ChatInputBar extends StatelessWidget {
  final TextEditingController controller;
  final Function(String) onChanged;
  final VoidCallback onSend;

  const _ChatInputBar(
      {required this.controller,
      required this.onChanged,
      required this.onSend});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
      color: Colors.grey[900],
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              style: const TextStyle(color: Colors.white),
              onChanged: onChanged,
              onSubmitted: (_) => onSend(),
              decoration: InputDecoration(
                hintText: 'Type a message...',
                hintStyle: TextStyle(color: Colors.grey[500]),
                filled: true,
                fillColor: Colors.grey[800],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(25.0),
                  borderSide: BorderSide.none,
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              ),
            ),
          ),
          const SizedBox(width: 8),
          CircleAvatar(
            backgroundColor: AppPrimaryColor,
            radius: 22,
            child: IconButton(
              icon: const Icon(Icons.send, color: Colors.white, size: 20),
              onPressed: onSend,
            ),
          ),
        ],
      ),
    );
  }
}
