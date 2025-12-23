import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:namer_app/helpers/home_widgets.dart'; 
import 'package:namer_app/services/chat_service.dart';
import 'package:namer_app/models/chat.dart';
import 'package:namer_app/theme/app_colors.dart';
import 'package:namer_app/router.dart';

class ArchivedChatsScreen extends StatelessWidget {
  const ArchivedChatsScreen({super.key});

  void _showArchivedOptions(BuildContext context, ChatModel chat) {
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
              title: const Text('Unarchive Chat', style: TextStyle(color: Colors.white)),
              onTap: () {
                context.read<ChatService>().updateChatStatus(chat.id, {'isArchived': false});
                Navigator.pop(context);
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {

    final archivedChats = context.watch<ChatService>().chats.where((c) => c.isArchived).toList();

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
                      child: Text('Your archive is empty', style: TextStyle(color: Colors.grey)),
                    )
                  : ListView.builder(
                      itemCount: archivedChats.length,
                      itemBuilder: (context, index) {
                        final chat = archivedChats[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12.0),
                          child: ChatTile(
                            chat: chat,
                            onTap: () => router.push('/home/chat/${chat.id}'),
                            onLongPress: () => _showArchivedOptions(context, chat),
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