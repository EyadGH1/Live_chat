import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:namer_app/helpers/action_button.dart';
import 'package:namer_app/helpers/search_bar.dart';
import 'package:namer_app/helpers/debouncer.dart';
import 'package:namer_app/helpers/filter_helper.dart'; 
import 'package:namer_app/helpers/home_widgets.dart';
import 'package:namer_app/models/chat.dart';
import 'package:namer_app/services/homepage_service.dart';
import 'package:namer_app/services/chat_service.dart';
import 'package:namer_app/theme/app_colors.dart';
import 'package:namer_app/router.dart';
import 'create_group.dart';
import 'archived_chats_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  final HomepageService _homepageService = HomepageService();
  final _debouncer = Debouncer(milliseconds: 500);

  List<ChatModel> _filteredChats = [];
  dynamic _matchedUser;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ChatService>().init();
      _loadChats();
    });
  }

  Future<void> _loadChats() async {
    setState(() => _isLoading = true);
    try {
      final chats = await _homepageService.getUserChats();
      if (mounted) {
        context.read<ChatService>().setInitialChats(chats);
        setState(() {
          _filteredChats = chats;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  void _onSearchChanged(String value) {
    final allChats = context.read<ChatService>().chats.where((c) => !c.isArchived).toList();
    
    setState(() {
      _filteredChats = filterItems<ChatModel>(
        allChats, 
        value, 
        (chat) => chat.name
      );
    });

    _debouncer.run(() async {
      if (value.isEmpty) {
        setState(() => _matchedUser = null);
        return;
      }
      
      try {
        final currentUserId = context.read<ChatService>().userId;
        if (currentUserId == null) return;

        final results = await _homepageService.searchGlobal(value, currentUserId);
        
        setState(() {
          _matchedUser = results.firstWhere(
            (res) => res['type'] == 'user', 
            orElse: () => null
          );
        });
      } catch (e) {
        print("Search error: $e");
      }
    });
  }

  void _showChatOptions(BuildContext context, ChatModel chat) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppDarkBackground,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(chat.isFavorite ? Icons.star : Icons.star_border, color: Colors.yellow),
              title: Text(chat.isFavorite ? 'Remove Favorite' : 'Mark Favorite', style: const TextStyle(color: Colors.white)),
              onTap: () {
                context.read<ChatService>().updateChatStatus(chat.id, {'isFavorite': !chat.isFavorite});
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.archive_outlined, color: Colors.blue),
              title: const Text('Archive Chat', style: TextStyle(color: Colors.white)),
              onTap: () {
                context.read<ChatService>().updateChatStatus(chat.id, {'isArchived': true});
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: AppErrorColor),
              title: const Text('Delete Chat', style: TextStyle(color: AppErrorColor)),
              onTap: () {
                Navigator.pop(context);
                _confirmDelete(context, chat);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, ChatModel chat) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppDarkBackground,
        title: const Text("Delete Chat", style: TextStyle(color: Colors.white)),
        content: Text("Delete conversation with ${chat.name}?", style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          TextButton(
            onPressed: () {
              context.read<ChatService>().deleteChat(chat.id);
              Navigator.pop(context);
            }, 
            child: const Text("Delete", style: TextStyle(color: AppErrorColor))
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final allServiceChats = context.watch<ChatService>().chats;
    final archivedCount = allServiceChats.where((c) => c.isArchived).length;
    
    final displayChats = _searchController.text.isEmpty 
        ? allServiceChats.where((c) => !c.isArchived).toList() 
        : _filteredChats;

    return Scaffold(
      backgroundColor: AppDarkBackground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Column(
            children: [
              const SizedBox(height: 20),
              ActionButton(
                text: 'Create a group', 
                icon: Icons.group_add_outlined, 
                color: AppPrimaryColor, 
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const NewGroupScreen()))
              ),
              const SizedBox(height: 15),
              CustomSearchBar(
                controller: _searchController, 
                onChanged: _onSearchChanged
              ),
              const SizedBox(height: 30),
              SectionHeader(title: 'Chats'),
              const SizedBox(height: 20),
              Expanded(
                child: _isLoading 
                  ? const Center(child: CircularProgressIndicator(color: AppPrimaryColor))
                  : RefreshIndicator(
                      onRefresh: _loadChats,
                      child: CustomScrollView(
                        slivers: [
                          if (archivedCount > 0 && _searchController.text.isEmpty)
                            SliverToBoxAdapter(
                              child: ListTile(
                                leading: const Icon(Icons.archive_outlined, color: Colors.grey),
                                title: const Text('Archived', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                trailing: Text('$archivedCount', style: const TextStyle(color: AppPrimaryColor)),
                                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => ArchivedChatsScreen())),
                              ),
                            ),
                          SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (context, index) => Padding(
                                padding: const EdgeInsets.only(bottom: 12.0),
                                child: ChatTile(
                                  chat: displayChats[index],
                                  onTap: () async {
                                    await router.push('/home/chat/${displayChats[index].id}');
                                    _loadChats();
                                  },
                                  onLongPress: () => _showChatOptions(context, displayChats[index]),
                                ),
                              ),
                              childCount: displayChats.length,
                            ),
                          ),
                          if (_matchedUser != null) ...[
                            const SliverToBoxAdapter(child: SizedBox(height: 30)),
                            SliverToBoxAdapter(child: SectionHeader(title: 'Users')),
                            const SliverToBoxAdapter(child: SizedBox(height: 20)),
                            SliverToBoxAdapter(
                              child: UserSearchTile(
                                username: _matchedUser['name'], 
                                onTap: () async {
                                  final chatId = await _homepageService.getOrCreateChat(_matchedUser['id']);
                                  router.push('/home/chat/$chatId');
                                  _loadChats();
                                },
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}