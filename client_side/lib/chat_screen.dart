import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'chat_service.dart';

// MAIN CHAT SCREEN WIDGET
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  // Default room for immediate joining
  final TextEditingController _roomController = TextEditingController(text: 'flutter_room'); 
  final ScrollController _scrollController = ScrollController(); // For automatic scroll

  @override
  void dispose() {
    _messageController.dispose();
    _roomController.dispose();
    _scrollController.dispose();
    super.dispose();
  }
  
  // Function to scroll to the bottom when new content arrives
  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0.0, // Using 0.0 because the list is reversed (new messages at the bottom)
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _sendMessageAction(ChatService chatService) {
    final text = _messageController.text.trim();
    if (text.isNotEmpty) {
      chatService.sendMessage(text);
      _messageController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    //Access the ChatService and listen for changes with context.watch
    final chatService = context.watch<ChatService>();
    final isConnected = chatService.socket?.connected == true;
    final messages = chatService.messages;
    
    // Call scroll function after the message list is updated
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());

    // MAIN CHAT STRUCTURE
    return Scaffold(
      backgroundColor: Colors.grey[900], 
      
      appBar: AppBar(
        elevation: 0, 
        backgroundColor: Colors.grey[900],
        title: Text(
          'Chat - Room: ${chatService.currentRoom ?? "Not Joined"}', 
          style: const TextStyle(color: Colors.white, fontSize: 16),
        ),
        actions: [
          // Join Room Button, visible if not joined
          if (chatService.currentRoom == null) 
            TextButton(
              onPressed: () => chatService.joinRoom(_roomController.text.trim()),
              child: Text(
                'Join ${_roomController.text}', 
                style: TextStyle(color: isConnected ? Colors.greenAccent : Colors.redAccent, fontSize: 14),
              )
            ),
          // Connection Indicator in the AppBar
          Padding(
            padding: const EdgeInsets.only(right: 12.0),
            child: Icon(
              Icons.circle,
              size: 12,
              color: isConnected ? Colors.greenAccent : Colors.redAccent,
            ),
          )
        ],
      ),
      
      body: Column(
        children: [
          // MESSAGE LIST WITH CUSTOM BUBBLES
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              reverse: true, // Display new messages at the bottom
              itemCount: messages.length,
              itemBuilder: (context, index) {
                final message = messages[messages.length - 1 - index];
                
                // Determine if the message is from the current user or someone else
                final isMe = message.sender == chatService.userName;

                return MessageBubble(
                  isMe: isMe,
                  message: message.message,
                  time: message.timestamp, 
                );
              },
            ),
          ),
          
          // LIVE DRAFT BUBBLE / Connection Status
          if (chatService.otherUserDraft.isNotEmpty)
            _buildDraftBubble(chatService.otherUserDraft, chatService.otherUserTyping)
          else
            // Show connection status if no one is currently typing
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  isConnected ? 'Connected' : 'Disconnected', 
                  style: TextStyle(
                    fontStyle: FontStyle.italic, 
                    color: isConnected ? Colors.greenAccent : Colors.redAccent, 
                    fontSize: 12
                  ),
                ),
              ),
            ),
          
          _buildInputBar(context, chatService),
        ],
      ),
    );
  }

  // HELPER WIDGET: LIVE DRAFT BUBBLE
  Widget _buildDraftBubble(String draft, String sender) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(left: 10, right: 80, top: 5, bottom: 5),
        padding: const EdgeInsets.all(12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          color: Colors.grey.shade600.withOpacity(0.5), 
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
            bottomRight: Radius.circular(16), 
            bottomLeft: Radius.zero,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$sender is typing...',
              style: const TextStyle(color: Colors.white70, fontSize: 10, fontStyle: FontStyle.italic),
            ),
            const SizedBox(height: 4),
            Text(
              draft,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // HELPER WIDGET: BOTTOM INPUT BAR
  Widget _buildInputBar(BuildContext context, ChatService chatService) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
      color: Colors.grey[850], 
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _messageController,
              style: const TextStyle(color: Colors.white), 
              onChanged: (text) {

                chatService.sendTypingUpdate(text); 
              },
              onSubmitted: (_) => _sendMessageAction(chatService),
              decoration: InputDecoration(
                hintText: 'Message',
                hintStyle: TextStyle(color: Colors.grey[500]),
                filled: true,
                fillColor: Colors.grey[800], 
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30.0),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Send Button
          Container(
            decoration: const BoxDecoration(
              color: Color(0xFF8A2BE2), 
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: const Icon(Icons.send, color: Colors.white),
              onPressed: () => _sendMessageAction(chatService),
            ),
          ),
        ],
      ),
    );
  }
}

// HELPER WIDGET: MESSAGE BUBBLE
class MessageBubble extends StatelessWidget {
  final bool isMe;
  final String message;
  final String time;

  const MessageBubble({
    super.key,
    required this.isMe,
    required this.message,
    required this.time,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        padding: const EdgeInsets.all(12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          color: isMe ? const Color(0xFF8A2BE2) : Colors.grey.shade300, 
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: isMe ? const Radius.circular(16) : Radius.zero,
            bottomRight: isMe ? Radius.zero : const Radius.circular(16),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              message,
              style: TextStyle(
                color: isMe ? Colors.white : Colors.black, 
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              time,
              style: TextStyle(
                color: isMe ? Colors.white70 : Colors.black54,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}