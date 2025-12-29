import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:namer_app/helpers/InputField.dart';
import 'package:namer_app/helpers/action_button.dart';
import 'package:namer_app/helpers/filter_helper.dart';
import 'package:namer_app/helpers/search_bar.dart';
import 'package:namer_app/models/contact.dart';
import 'package:namer_app/services/contacts_service.dart';
import 'package:namer_app/theme/app_colors.dart';
import 'package:namer_app/router.dart';

class ContactsScreen extends StatefulWidget {
  const ContactsScreen({super.key});

  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  final ContactService _contactService = ContactService ();
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();

  List<ContactModel> _contacts = [];
  List<ContactModel> _filteredContacts = [];
  int _pendingCount = 0;
  bool _isLoading = true;
  bool _isSendingRequest = false;

  @override
  void initState() {
    super.initState();
    _loadContacts();
    _loadPendingCount();
  }

  Future<void> _loadContacts() async {
    setState(() => _isLoading = true);
    try {
      final contacts = await _contactService.getContacts();
      if (mounted) {
        setState(() {
          _contacts = contacts;
          _filteredContacts = contacts;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showSnackBar('Failed to load contacts: $e', isError: true);
      }
    }
  }

  Future<void> _loadPendingCount() async {
    try {
      final requests = await _contactService.getContactRequests();
      if (mounted) {
        setState(() => _pendingCount = requests.length);
      }
    } catch (e) {
      // Silently fail for count
    }
  }

  void _onSearchChanged(String query) {
    setState(() {
      _filteredContacts = filterItems<ContactModel>(
        _contacts,
        query,
        (contact) => contact.contact.username,
      );
    });
  }

  Future<void> _sendContactRequest() async {
    final username = _usernameController.text.trim();
    
    if (username.isEmpty) {
      _showSnackBar('Please enter a username', isError: true);
      return;
    }

    setState(() => _isSendingRequest = true);
    
    try {
      final message = await _contactService.sendContactRequest(username);
      if (mounted) {
        _usernameController.clear();
        _showSnackBar(message);
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar(e.toString().replaceAll('Exception: ', ''), isError: true);
      }
    } finally {
      if (mounted) {
        setState(() => _isSendingRequest = false);
      }
    }
  }

  Future<void> _startChatWithContact(ContactModel contact) async {
    try {
      final chatId = await _contactService.startChatWithContact(contact.contact.id);
      if (mounted) {
        context.push('/home/chat/$chatId');
      }
    } catch (e) {
      _showSnackBar('Failed to start chat: $e', isError: true);
    }
  }

  void _showContactOptions(BuildContext context, ContactModel contact) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppDarkBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20))
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(
                contact.isFavorite ? Icons.star : Icons.star_border, 
                color: Colors.yellow
              ),
              title: Text(
                contact.isFavorite ? 'Remove Favorite' : 'Mark Favorite', 
                style: const TextStyle(color: Colors.white)
              ),
              onTap: () async {
                Navigator.pop(context);
                try {
                  await _contactService.updateContactStatus(
                    contact.id, 
                    {'isFavorite': !contact.isFavorite}
                  );
                  _loadContacts();
                } catch (e) {
                  _showSnackBar('Failed to update: $e', isError: true);
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: AppErrorColor),
              title: const Text('Delete Contact', style: TextStyle(color: AppErrorColor)),
              onTap: () {
                Navigator.pop(context);
                _confirmDelete(context, contact);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, ContactModel contact) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppDarkBackground,
        title: const Text("Delete Contact", style: TextStyle(color: Colors.white)),
        content: Text(
          "Are you sure you want to remove ${contact.contact.username} from your contacts?", 
          style: const TextStyle(color: Colors.white70)
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context), 
            child: const Text("Cancel")
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              try {
                await _contactService.deleteContact(contact.contact.id);
                _loadContacts();
              } catch (e) {
                _showSnackBar('Failed to delete: $e', isError: true);
              }
            }, 
            child: const Text("Delete", style: TextStyle(color: AppErrorColor))
          ),
        ],
      ),
    );
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppErrorColor : Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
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
              
              // Header with pending requests button
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Contacts',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  // Pending requests button
                  if (_pendingCount > 0)
                    Container(
                      decoration: BoxDecoration(
                        color: AppPrimaryColor.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppPrimaryColor, width: 1),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () async {
                            await context.push('/contacts/requests');
                            _loadContacts();
                            _loadPendingCount();
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.person_add,
                                  color: AppPrimaryColor,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Requests',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppPrimaryColor,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '$_pendingCount',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              
              const SizedBox(height: 20),
              
              // Add contact section
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [ 
                    const Text(
                      'Add Contact',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: InputField(
                            hintText: 'Enter username',
                            controller: _usernameController,
                            fillColor: AppDarkBackground,
                            borderRadius: 8,
                            onSubmitted: _sendContactRequest,
                          ),
                        ),
                        const SizedBox(width: 12),
                            ActionButton(
                              width: 90,
                              text: 'Send',
                              color: AppPrimaryColor,
                              isLoading: _isSendingRequest,
                              onPressed: _sendContactRequest,
                            ),
                      ],
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 20),
              
              // Search bar
              CustomSearchBar(
                controller: _searchController,
                onChanged: _onSearchChanged,
                  hintText: 'Search contacts...',
              ),
              
              const SizedBox(height: 20),
              
              // Contacts list header
              Row(
                children: [
                  const Text(
                    'All Contacts',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '— ${_filteredContacts.length}',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.4),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 12),
              
              // Contacts list
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async {
                    await _loadContacts();
                    await _loadPendingCount();
                  },
                  color: AppPrimaryColor,
                  child: _isLoading
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: const [
                            SizedBox(height: 200),
                            Center(
                              child: CircularProgressIndicator(
                                color: AppPrimaryColor,
                              ),
                            ),
                          ],
                        )
                      : _filteredContacts.isEmpty
                          ? ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              children: [
                                const SizedBox(height: 200),
                                _buildEmptyState(),
                              ],
                            )
                          : ListView.builder(
                              physics: const AlwaysScrollableScrollPhysics(),
                              itemCount: _filteredContacts.length,
                              itemBuilder: (context, index) {
                                final contact = _filteredContacts[index];
                                return _buildContactTile(contact);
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

  Widget _buildContactTile(ContactModel contact) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        onLongPress: () => _showContactOptions(context, contact),
        leading: CircleAvatar(
          backgroundColor: AppPrimaryColor,
          child: Text(
            contact.contact.username[0].toUpperCase(),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Row(
          children: [
            Text(
              contact.contact.username,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (contact.isFavorite)
              const Padding(
                padding: EdgeInsets.only(left: 6),
                child: Icon(Icons.star, color: Colors.yellow, size: 16),
              ),
          ],
        ),
        subtitle: Text(
          contact.contact.email,
          style: TextStyle(
            color: Colors.white.withOpacity(0.5),
            fontSize: 12,
          ),
        ),
        trailing: ElevatedButton.icon(
          onPressed: () => _startChatWithContact(contact),
          icon: const Icon(Icons.chat_bubble_outline, size: 18),
          label: const Text('Chat'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppPrimaryColor,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return ListView(
      children: [
        const SizedBox(height: 60),
        Icon(
          Icons.people_outline,
          size: 80,
          color: Colors.white.withOpacity(0.3),
        ),
        const SizedBox(height: 24),
        Text(
          _searchController.text.isEmpty
              ? 'No contacts yet'
              : 'No contacts found',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white.withOpacity(0.7),
            fontSize: 20,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40.0),
          child: Text(
            _searchController.text.isEmpty
                ? 'Add contacts by entering their username above'
                : 'Try a different search term',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withOpacity(0.4),
              fontSize: 14,
            ),
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _usernameController.dispose();
    super.dispose();
  }
}