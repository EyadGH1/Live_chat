import 'package:flutter/material.dart';
import 'package:namer_app/models/chat.dart';
import 'package:namer_app/theme/app_colors.dart';
import 'package:provider/provider.dart';
import 'package:namer_app/services/chat_service.dart';

class SectionHeader extends StatelessWidget {
  final String title;
  const SectionHeader({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Container(
            height: 3,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppPrimaryColor, AppPrimaryColor.withOpacity(0.0)],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class UserSearchTile extends StatelessWidget {
  final String username;
  final VoidCallback onTap;

  const UserSearchTile({super.key, required this.username, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: Colors.blueGrey,
              child: Text(
                username.isNotEmpty ? username[0].toUpperCase() : '?',
                style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(username, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text('Tap to start chatting', style: TextStyle(color: Colors.grey[400], fontSize: 14)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ChatTile extends StatelessWidget {
  final ChatModel chat;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const ChatTile({
    super.key,
    required this.chat,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final chatService = context.watch<ChatService>();
    final myId = chatService.userId ?? '';
    
    bool isOnline = false;
    if (!chat.isGroup) {
      final partner = chat.getChatPartner(myId);
      if (partner != null) {
        isOnline = chatService.userPresence[partner.id] ?? false;
      }
    }

    final lastMessageTime = chat.lastMessage != null
        ? "${chat.lastMessage!.createdAt.hour.toString().padLeft(2, '0')}:${chat.lastMessage!.createdAt.minute.toString().padLeft(2, '0')}"
        : "";

    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Stack(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: AppPrimaryColor,
                  child: Text(
                    chat.name.isNotEmpty ? chat.name[0].toUpperCase() : '?',
                    style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ),
                if (!chat.isGroup)
                  Positioned(
                    right: 2,
                    bottom: 2,
                    child: Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: isOnline ? AppSuccessColor : Colors.grey,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppDarkBackground, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Text(chat.name, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
                          if (chat.isFavorite)
                            const Padding(
                              padding: EdgeInsets.only(left: 6),
                              child: Icon(Icons.star, color: Colors.yellow, size: 16),
                            ),
                        ],
                      ),
                      Text(
                        lastMessageTime,
                        style: TextStyle(
                          color: chat.unreadCount > 0 ? AppPrimaryColor : Colors.grey,
                          fontSize: 12,
                          fontWeight: chat.unreadCount > 0 ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          chat.isTyping ? 'is writing...' : (chat.lastMessage?.text ?? 'No messages yet'),
                          style: TextStyle(
                            color: chat.isTyping ? AppPrimaryColor : Colors.grey[400],
                            fontSize: 14,
                            fontStyle: chat.isTyping ? FontStyle.italic : FontStyle.normal,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (chat.unreadCount > 0)
                        Container(
                          padding: const EdgeInsets.all(6),
                          margin: const EdgeInsets.only(left: 8),
                          decoration: const BoxDecoration(color: AppPrimaryColor, shape: BoxShape.circle),
                          child: Text('${chat.unreadCount}', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}