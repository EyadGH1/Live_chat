import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:namer_app/helpers/home_widgets.dart';
import 'package:namer_app/services/chat_service.dart';
import 'package:namer_app/models/chat.dart';
import 'package:namer_app/theme/app_colors.dart';
import 'package:namer_app/helpers/chat_tile.dart';

class ArchivedChatsScreen extends StatelessWidget {
  const ArchivedChatsScreen({super.key});

  void _showArchivedOptions(BuildContext context, ChatModel chat) {
    final chatService = context.read<ChatService>();
    showModalBottomSheet(
      context: context,
      backgroundColor: AppDarkBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.unarchive_outlined, color: Colors.blue),
              title: const Text('Unarchive Chat',
                  style: TextStyle(color: Colors.white)),
              onTap: () {
                chatService.updateChatStatus(chat.id, {'isArchived': false});
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: Icon(
                chat.isFavorite ? Icons.push_pin : Icons.push_pin_outlined,
                color: Colors.tealAccent,
              ),
              title: Text(
                chat.isFavorite ? 'Unpin Chat' : 'Pin Chat',
                style: const TextStyle(color: Colors.white),
              ),
              onTap: () {
                chatService.updateChatStatus(
                    chat.id, {'isFavorite': !chat.isFavorite});
                Navigator.pop(context);
              },
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Get chat service reference
    final chatService = context.watch<ChatService>();

    // Filter for archived chats
    final archivedChats = chatService.chats.where((c) => c.isArchived).toList();

    return Scaffold(
      backgroundColor: AppDarkBackground,
      appBar: AppBar(
        backgroundColor: AppDarkBackground,
        elevation: 0,
        title: const Text('Archived', style: TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20.0),
        child: Column(
          children: [
            const SizedBox(height: 10),
            const SectionHeader(title: 'Hidden Chats'),
            const SizedBox(height: 20),
            Expanded(
              child: archivedChats.isEmpty
                  ? const Center(
                      child: Text('Your archive is empty',
                          style: TextStyle(color: Colors.grey)),
                    )
                  : ListView.builder(
                      itemCount: archivedChats.length,
                      itemBuilder: (context, index) {
                        final chat = archivedChats[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12.0),
                          child: ChatTile(
                            chat: chat,
                            onTap: () => context.push('/home/chat/${chat.id}'),
                            onToggleFavorite: () =>
                                chatService.updateChatStatus(
                              chat.id,
                              {'isFavorite': !chat.isFavorite},
                            ),
                            // In this screen, swipe to archive (Left) acts as Unarchive
                            onToggleArchive: () => chatService.updateChatStatus(
                              chat.id,
                              {'isArchived': false},
                            ),
                            onDelete: () {
                              // Add a delete confirmation here
                            },
                            onMore: () => _showArchivedOptions(context, chat),
                            onLongPress: () =>
                                _showArchivedOptions(context, chat),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
