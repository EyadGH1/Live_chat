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

  List<ChatModel> _chats = []; // Local active chats
  List<ChatModel> _foundChats = []; // Results currently displayed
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
      setState(() {
        _chats = chats;
        _foundChats = chats;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  /// Handles searching across the global database
  void runFilter(String enteredKeyword) async {
    if (enteredKeyword.isEmpty) {
      setState(() => _foundChats = _chats);
      return;
    }

    try {
      final userData = await _authService.getUserData();
      final currentUserId = userData['id'];

      if (currentUserId == null) return;

      // Fetch global results (Users and Groups)
      final List<dynamic> results =
          await _homepageService.searchGlobal(enteredKeyword, currentUserId);

      setState(() {
        _foundChats = results.map((json) => ChatModel.fromJson(json)).toList();
      });
    } catch (e) {
      debugPrint("Search error: $e");
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
                    _debouncer.run(() {
                      runFilter(value);
                    });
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
                        : _foundChats.isEmpty
                            ? const Center(
                                child: Text(
                                  'No results found',
                                  style: TextStyle(color: Colors.grey),
                                ),
                              )
                            : RefreshIndicator(
                                onRefresh: _loadChats,
                                color: AppPrimaryColor,
                                child: ListView.separated(
                                  itemCount: _foundChats.length,
                                  separatorBuilder: (context, index) =>
                                      const SizedBox(height: 12),
                                  itemBuilder: (context, index) {
                                    final chat = _foundChats[index];
                                    return _ChatTile(
                                      chat: chat,
                                      onTap: () async {
                                        try {
                                          if (chat.type == 'user') {
                                            // 1. New DM Handshake
                                            final chatId =
                                                await _homepageService
                                                    .getOrCreateChat(chat.id);
                                            router.go('/home/chat/$chatId');
                                          } else if (chat.type == 'group' &&
                                              chat.joinCode != null) {
                                            // 2. Joining New Group
                                            await _homepageService
                                                .joinGroup(chat.joinCode!);
                                            router.go('/home/chat/${chat.id}');
                                          } else {
                                            // 3. Existing Chat
                                            router.go('/home/chat/${chat.id}');
                                          }
                                        } catch (e) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                                content:
                                                    Text('Action failed: $e')),
                                          );
                                        }
                                      },
                                    );
                                  },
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

class _ChatTile extends StatelessWidget {
  final ChatModel chat;
  final VoidCallback onTap;

  const _ChatTile({
    required this.chat,
    required this.onTap,
  });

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
            // Avatar with Type-based color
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
            // Chat info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        chat.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (chat.type != 'chat') ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.white10,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            chat.type.toUpperCase(),
                            style: const TextStyle(
                                color: Colors.grey, fontSize: 10),
                          ),
                        ),
                      ]
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    chat.lastMessage?.text ??
                        (chat.type == 'user'
                            ? 'Tap to start chatting'
                            : 'No messages yet'),
                    style: TextStyle(
                      color: Colors.grey[400],
                      fontSize: 14,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
