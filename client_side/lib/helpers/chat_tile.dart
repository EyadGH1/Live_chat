import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/chat.dart';
import '../theme/app_colors.dart';

class ChatTile extends StatelessWidget {
  final ChatModel chat;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;
  final VoidCallback onToggleArchive;
  final VoidCallback onDelete;
  final VoidCallback onMore;
  final VoidCallback? onLongPress; // Added this back

  const ChatTile({
    super.key,
    required this.chat,
    required this.onTap,
    required this.onToggleFavorite,
    required this.onToggleArchive,
    required this.onDelete,
    required this.onMore,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final bool isLargeScreen = MediaQuery.of(context).size.width > 500;
    final lastMsg = chat.lastMessage;

    return Dismissible(
      key: Key('chat_tile_${chat.id}'),
      // Swipe Right = Favorite | Swipe Left = Archive
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          onToggleFavorite();
        } else {
          onToggleArchive();
        }
        return false; // Prevent tile from disappearing until list refreshes
      },
      background: _buildSwipeBackground(
        color: Colors.yellow.withOpacity(0.8),
        icon: chat.isFavorite ? Icons.star_border : Icons.star,
        alignment: Alignment.centerLeft,
      ),
      secondaryBackground: _buildSwipeBackground(
        color: Colors.blue.withOpacity(0.8),
        icon: chat.isArchived ? Icons.unarchive : Icons.archive,
        alignment: Alignment.centerRight,
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: chat.unreadCount > 0
              ? AppPrimaryColor.withOpacity(0.05)
              : Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(16),
        ),
        child: ListTile(
          onTap: onTap,
          onLongPress: onLongPress, // Fixed: Added listener here
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          leading: _buildAvatar(),
          title: _buildTitle(lastMsg),
          subtitle: _buildSubtitle(lastMsg),
          trailing: _buildTrailing(isLargeScreen),
        ),
      ),
    );
  }

  // --- UI Sub-Widgets ---

  Widget _buildAvatar() {
    return Stack(
      children: [
        CircleAvatar(
          radius: 28,
          backgroundColor: AppPrimaryColor,
          child: Text(chat.name[0].toUpperCase(),
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold)),
        ),
        if (chat.unreadCount > 0)
          Positioned(
            right: 0,
            top: 0,
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: const BoxDecoration(
                  color: AppPrimaryColor, shape: BoxShape.circle),
              child: Text('${chat.unreadCount}',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold)),
            ),
          ),
      ],
    );
  }

  Widget _buildTitle(LastMessage? lastMsg) {
    return Row(
      children: [
        Expanded(
          child: Text(chat.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16)),
        ),
        if (lastMsg != null)
          Text(
            DateFormat('hh:mm a').format(lastMsg.createdAt),
            style:
                TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 12),
          ),
      ],
    );
  }

  Widget _buildSubtitle(LastMessage? lastMsg) {
    return Padding(
      padding: const EdgeInsets.only(top: 4.0),
      child: Row(
        children: [
          if (chat.isTyping)
            const Text('typing...',
                style: TextStyle(
                    color: AppPrimaryColor,
                    fontStyle: FontStyle.italic,
                    fontSize: 14))
          else
            Expanded(
              child: Text(
                lastMsg?.text ?? 'No messages yet',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: Colors.white.withOpacity(0.6), fontSize: 14),
              ),
            ),
          if (chat.isFavorite)
            const Icon(Icons.star, color: Colors.yellow, size: 14),
          if (chat.isArchived)
            const Icon(Icons.archive, color: Colors.blue, size: 14),
        ],
      ),
    );
  }

  Widget _buildTrailing(bool isLargeScreen) {
    if (isLargeScreen) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
              icon: Icon(chat.isFavorite ? Icons.star : Icons.star_border,
                  color: Colors.yellow),
              onPressed: onToggleFavorite),
          IconButton(
              icon: Icon(chat.isArchived ? Icons.unarchive : Icons.archive,
                  color: Colors.blue),
              onPressed: onToggleArchive),
          IconButton(
              icon: const Icon(Icons.delete_outline, color: AppErrorColor),
              onPressed: onDelete),
        ],
      );
    }
    return IconButton(
      icon: const Icon(Icons.more_vert, color: Colors.white70),
      onPressed: onMore,
    );
  }

  Widget _buildSwipeBackground(
      {required Color color,
      required IconData icon,
      required Alignment alignment}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      alignment: alignment,
      decoration:
          BoxDecoration(color: color, borderRadius: BorderRadius.circular(16)),
      child: Icon(icon, color: Colors.white, size: 28),
    );
  }
}
