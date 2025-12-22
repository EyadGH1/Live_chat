import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/chat_service.dart';
import 'package:namer_app/theme/app_colors.dart';

class ChatScreen extends StatefulWidget {
  final String chatId;

  const ChatScreen({super.key, required this.chatId});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final service = context.read<ChatService>();
      service.joinRoom(widget.chatId);

      // This MUST be called to fill the 'messages' list
      service.fetchMessageHistory(widget.chatId);
    });
  }

  @override
  void dispose() {
    context.read<ChatService>().leaveChat();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0.0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  void _sendMessageAction(ChatService chatService) {
    final text = _messageController.text.trim();
    if (text.isNotEmpty) {
      chatService.sendMessage(widget.chatId, text);
      _messageController.clear();
      // Clear the "typing" status on the other end immediately
      chatService.sendTypingUpdate(widget.chatId, "");
      _scrollToBottom();
    }
  }

  @override
  Widget build(BuildContext context) {
    final chatService = context.watch<ChatService>();
    final isConnected = chatService.socket?.connected == true;
    final messages = chatService.messages;
    final String myId = chatService.userId ?? '';

    return Scaffold(
      backgroundColor: AppDarkBackground,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: AppDarkBackground,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Chat',
                style: TextStyle(color: Colors.white, fontSize: 18)),
            Text(
              isConnected ? 'Connected' : 'Connecting...',
              style: TextStyle(
                color: isConnected ? AppSuccessColor : AppErrorColor,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              reverse: true,
              itemCount: messages.length,
              itemBuilder: (context, index) {
                final message = messages[index];
                final bool isMe = message.senderId == myId;

                return MessageBubble(
                  isMe: isMe,
                  message: message.text,
                  time: message.timestamp,
                  status: message.status,
                );
              },
            ),
          ),

          // REAL-TIME TYPING BUBBLE
          if (chatService.otherUserDraft.isNotEmpty)
            _buildDraftBubble(
                chatService.otherUserDraft, chatService.otherUserTyping),

          _buildInputBar(context, chatService),
        ],
      ),
    );
  }

  Widget _buildDraftBubble(String draft, String sender) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 20, bottom: 4),
            child: Text(
              '$sender is typing...',
              style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 10,
                  fontStyle: FontStyle.italic),
            ),
          ),
          Container(
            margin: const EdgeInsets.only(left: 14, right: 80, bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.08),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
                bottomRight: Radius.circular(16),
                bottomLeft: Radius.zero,
              ),
              border: Border.all(color: Colors.white10),
            ),
            child: Text(
              draft,
              style: const TextStyle(color: Colors.white70, fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputBar(BuildContext context, ChatService chatService) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 12.0),
      color: Colors.grey[900],
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _messageController,
              style: const TextStyle(color: Colors.white),
              onChanged: (text) =>
                  chatService.sendTypingUpdate(widget.chatId, text),
              onSubmitted: (_) => _sendMessageAction(chatService),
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
            child: IconButton(
              icon: const Icon(Icons.send, color: Colors.white, size: 20),
              onPressed: () => _sendMessageAction(chatService),
            ),
          ),
        ],
      ),
    );
  }
}

class MessageBubble extends StatelessWidget {
  final bool isMe;
  final String message;
  final String time;
  final String status;

  const MessageBubble({
    super.key,
    required this.isMe,
    required this.message,
    required this.time,
    required this.status,
  });

  Widget _buildStatusIcon(String status) {
    switch (status) {
      case 'sent':
        return const Icon(Icons.done, size: 14, color: Colors.grey);
      case 'delivered':
        return const Icon(Icons.done_all, size: 14, color: Colors.grey);
      case 'seen':
        return const Icon(Icons.done_all, size: 14, color: AppPrimaryColor);
      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Column(
        crossAxisAlignment:
            isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            padding: const EdgeInsets.all(12),
            constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.75),
            decoration: BoxDecoration(
              color: isMe ? AppPrimaryColor : Colors.grey[800],
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(16),
                topRight: const Radius.circular(16),
                bottomLeft: isMe ? const Radius.circular(16) : Radius.zero,
                bottomRight: isMe ? Radius.zero : const Radius.circular(16),
              ),
            ),
            child: Text(
              message,
              style: const TextStyle(
                  color: Colors.white, fontSize: 15, height: 1.3),
            ),
          ),
          Padding(
            padding: EdgeInsets.only(
                left: isMe ? 0 : 20, right: isMe ? 20 : 0, bottom: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  time,
                  style: const TextStyle(color: Colors.grey, fontSize: 10),
                ),
                if (isMe) ...[
                  const SizedBox(width: 4),
                  _buildStatusIcon(status),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}