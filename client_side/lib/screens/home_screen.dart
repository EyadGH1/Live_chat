import 'package:flutter/material.dart';
import 'package:namer_app/models/chat.dart';
import 'package:namer_app/router.dart';
import 'package:namer_app/services/homepage_service.dart';
import 'package:namer_app/services/auth_service.dart'; // Added
import 'package:namer_app/theme/app_colors.dart';
import 'package:namer_app/helpers/action_button.dart';
import 'create_group.dart';
import 'package:namer_app/helpers/search_bar.dart';
import 'package:namer_app/helpers/debouncer.dart';
import 'package:provider/provider.dart';
import 'package:namer_app/services/chat_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  final HomepageService _homepageService = HomepageService();
  final AuthService _authService = AuthService();
  final _debouncer = Debouncer(milliseconds: 500);

  List<ChatModel> _filteredChats = []; // Results currently displayed
  dynamic _matchedUser;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // 1. Establish Socket Connection
      context.read<ChatService>().init();

      // 2. TRIGGER THE DATA FETCH (This was missing!)
      _loadChats();
    });
  }

  /// Loads the user's current chats for the home screen
  Future<void> _loadChats() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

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
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  /// Handles searching across the global database
  void runFilter(String enteredKeyword) {
    final allChats = context.read<ChatService>().chats;
    setState(() {
      if (enteredKeyword.isEmpty) {
        _filteredChats = allChats;
      } else {
        _filteredChats = allChats.where((chat) {
          return chat.name.toLowerCase().contains(enteredKeyword.toLowerCase());
        }).toList();
      }
    });

    _debouncer.run(() async {
      if (enteredKeyword.isEmpty) {
        setState(() => _matchedUser = null);
        return;
      }

      final result = await _homepageService.searchUserExact(enteredKeyword);
      setState(() {
        _matchedUser = result;
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chatServiceChats = context.watch<ChatService>().chats;
    final displayChats = _searchController.text.isEmpty ? chatServiceChats : _filteredChats;

    return Scaffold(
      backgroundColor: AppDarkBackground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),

              // Create a group button
              ActionButton(
                text: 'Create a group',
                icon: Icons.group_add_outlined,
                color: AppPrimaryColor,
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => const NewGroupScreen()),
                  );
                },
              ),

              const SizedBox(height: 15),

              CustomSearchBar(
                  controller: _searchController,
                  onChanged: (value) {
                    runFilter(value);
                  }),

              const SizedBox(height: 30),

              // Chats header
              Row(
                children: [
                  const Text(
                    'Chats',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      height: 3,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppPrimaryColor,
                            AppPrimaryColor.withOpacity(0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // Chat list
              Expanded(
                child: _isLoading
                    ? const Center(
                        child:
                            CircularProgressIndicator(color: AppPrimaryColor),
                      )
                    : _errorMessage != null
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Text(
                                  'Error loading chats',
                                  style: TextStyle(color: Colors.red),
                                ),
                                const SizedBox(height: 10),
                                ElevatedButton(
                                  onPressed: _loadChats,
                                  child: const Text('Retry'),
                                ),
                              ],
                            ),
                          )
                        : RefreshIndicator(
                                onRefresh: _loadChats,
                                color: AppPrimaryColor,
                                child: CustomScrollView(
                                  slivers: [
                                    if (displayChats.isNotEmpty)
                                      SliverList(
                                        delegate: SliverChildBuilderDelegate(
                                          (context, index) {
                                            final chat = displayChats[index];
                                            return Padding(
                                              padding: const EdgeInsets.only(bottom: 12.0),
                                              child: _ChatTile(
                                                chat: chat,
                                                onTap: () async {
                                                  await router.push('/home/chat/${chat.id}');
                                                  _loadChats();
                                                },
                                              ),
                                            );
                                          },
                                          childCount: displayChats.length,
                                        ),
                                      ),
                                    if (_matchedUser != null) ...[
                                      const SliverToBoxAdapter(child: SizedBox(height: 30)),
                                      const SliverToBoxAdapter(
                                        child: _SectionHeader(title: 'Users'),
                                      ),
                                      const SliverToBoxAdapter(child: SizedBox(height: 20)),
                                      SliverToBoxAdapter(
                                        child: _UserSearchTile(
                                          username: _matchedUser['username'],
                                          onTap: () async {
                                            try {
                                              final chatId = await _homepageService.getOrCreateChat(_matchedUser['_id']);
                                              await router.push('/home/chat/$chatId');
                                              _loadChats();
                                            } catch (e) {
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                SnackBar(content: Text('Action failed: $e')),
                                              );
                                            }
                                          },
                                        ),
                                      ),
                                    ],
                                    if (displayChats.isEmpty && _matchedUser == null)
                                      const SliverFillRemaining(
                                        hasScrollBody: false,
                                        child: Center(
                                          child: Text(
                                            'No results found',
                                            style: TextStyle(color: Colors.grey),
                                          ),
                                        ),
                                      ),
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

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Container(
            height: 3,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppPrimaryColor,
                  AppPrimaryColor.withOpacity(0.0),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _UserSearchTile extends StatelessWidget {
  final String username;
  final VoidCallback onTap;

  const _UserSearchTile({required this.username, required this.onTap});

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
                username[0].toUpperCase(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    username,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tap to start chatting',
                    style: TextStyle(color: Colors.grey[400], fontSize: 14),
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

class _ChatTile extends StatelessWidget {
  final ChatModel chat;
  final VoidCallback onTap;

  const _ChatTile({
    required this.chat,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
  final lastMessageTime = chat.lastMessage != null
      ? "${chat.lastMessage!.createdAt.hour.toString().padLeft(2, '0')}:${chat.lastMessage!.createdAt.minute.toString().padLeft(2, '0')}"
      : "";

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
            backgroundColor:
                chat.type == 'user' ? Colors.blueGrey : AppPrimaryColor,
            child: Text(
              chat.name.isNotEmpty ? chat.name[0].toUpperCase() : '?',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      chat.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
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
                        chat.isTyping 
                            ? 'is writing...'
                            : (chat.lastMessage?.text ??
                                (chat.type == 'user'
                                    ? 'Tap to start chatting'
                                    : 'No messages yet')),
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
                        decoration: const BoxDecoration(
                          color: AppPrimaryColor,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '${chat.unreadCount}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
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