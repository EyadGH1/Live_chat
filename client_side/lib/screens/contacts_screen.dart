// lib/screens/contacts_screen.dart

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../helpers/InputField.dart';
import '../helpers/action_button.dart';
import '../helpers/filter_helper.dart';
import '../helpers/search_bar.dart';
import '../helpers/contact_tile.dart';
import '../models/contact.dart';
import '../services/contacts_service.dart';
import '../theme/app_colors.dart';

class ContactsScreen extends StatefulWidget {
  const ContactsScreen({super.key});

  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  final ContactService _contactService = ContactService();
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();

  List<ContactModel> _contacts = [];
  List<ContactModel> _filteredContacts = [];
  int _pendingCount = 0;
  bool _isLoading = true;
  bool _isSendingRequest = false;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
    _refreshTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      _loadPendingCount();
      _silentReloadContacts();
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _searchController.dispose();
    _usernameController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    await Future.wait([_loadContacts(), _loadPendingCount()]);
  }

  Future<void> _loadContacts() async {
    if (!mounted) return;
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
        _showSnackBar('Failed to load contacts', isError: true);
      }
    }
  }

  Future<void> _silentReloadContacts() async {
    try {
      final contacts = await _contactService.getContacts();
      if (mounted && _contacts.length != contacts.length) {
        setState(() {
          _contacts = contacts;
          _onSearchChanged(_searchController.text);
        });
      }
    } catch (e) {
      debugPrint("Silent reload failed: $e");
    }
  }

  Future<void> _loadPendingCount() async {
    try {
      final requests = await _contactService.getContactRequests();
      if (mounted && _pendingCount != requests.length) {
        setState(() => _pendingCount = requests.length);
      }
    } catch (e) {}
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
        _showSnackBar(e.toString().replaceAll('Exception: ', ''),
            isError: true);
      }
    } finally {
      if (mounted) setState(() => _isSendingRequest = false);
    }
  }

  Future<void> _startChatWithContact(ContactModel contact) async {
    try {
      final chatId =
          await _contactService.startChatWithContact(contact.contact.id);
      if (mounted) context.push('/home/chat/$chatId');
    } catch (e) {
      _showSnackBar('Failed to start chat', isError: true);
    }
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

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Contacts',
          style: TextStyle(
              color: Theme.of(context).textTheme.titleLarge?.color,
              fontSize: 28,
              fontWeight: FontWeight.bold),
        ),
        if (_pendingCount > 0)
          GestureDetector(
            onTap: () async {
              await context.push('/contacts/requests');
              _loadInitialData();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppPrimaryColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.person_add, color: Colors.white, size: 18),
                  const SizedBox(width: 8),
                  Text('$_pendingCount Requests',
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildAddContactSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Add Contact',
              style: TextStyle(
                  color: Theme.of(context).textTheme.titleMedium?.color,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: InputField(
                  hintText: 'Enter username',
                  controller: _usernameController,
                  icon: Icons.person_search,
                  onSubmitted: _sendContactRequest,
                ),
              ),
              const SizedBox(width: 12),
              ActionButton(
                width: 100,
                color: AppPrimaryColor,
                text: 'Send',
                isLoading: _isSendingRequest,
                onPressed: _sendContactRequest,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildListHeader() {
    return Row(
      children: [
        Text('All Contacts',
            style: TextStyle(
                color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.7),
                fontSize: 14,
                fontWeight: FontWeight.w600)),
        const SizedBox(width: 8),
        Text('— ${_filteredContacts.length}',
            style: TextStyle(
                color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.4),
                fontSize: 14)),
      ],
    );
  }

  void _showContactOptions(BuildContext context, ContactModel contact) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(contact.isFavorite ? Icons.star : Icons.star_border,
                  color: Colors.yellow),
              title: Text(
                  contact.isFavorite ? 'Remove Favorite' : 'Mark Favorite',
                  style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color)),
              onTap: () {
                Navigator.pop(context);
                _handleToggleFavorite(contact);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: AppErrorColor),
              title: const Text('Delete Contact',
                  style: TextStyle(color: AppErrorColor)),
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
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: Text("Delete Contact",
            style: TextStyle(color: Theme.of(context).textTheme.titleLarge?.color)),
        content: Text("Remove ${contact.contact.username} from contacts?",
            style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.7))),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel")),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              try {
                await _contactService.deleteContact(contact.contact.id);
                _loadContacts();
              } catch (e) {
                _showSnackBar('Delete failed', isError: true);
              }
            },
            child: const Text("Delete", style: TextStyle(color: AppErrorColor)),
          ),
        ],
      ),
    );
  }

  Future<void> _handleToggleFavorite(ContactModel contact) async {
    try {
      await _contactService
          .updateContactStatus(contact.id, {'isFavorite': !contact.isFavorite});
      _loadContacts();
    } catch (e) {
      _showSnackBar('Update failed', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              _buildHeader(),
              const SizedBox(height: 20),
              _buildAddContactSection(),
              const SizedBox(height: 20),
              CustomSearchBar(
                controller: _searchController,
                onChanged: _onSearchChanged,
                hintText: 'Search contacts...',
              ),
              const SizedBox(height: 20),
              _buildListHeader(),
              const SizedBox(height: 12),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _loadInitialData,
                  color: AppPrimaryColor,
                  child: _isLoading
                      ? const Center(
                          child:
                              CircularProgressIndicator(color: AppPrimaryColor))
                      : ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          itemCount: _filteredContacts.length,
                          itemBuilder: (context, index) {
                            final contact = _filteredContacts[index];
                            return ContactTile(
                              contact: contact,
                              onChat: () => _startChatWithContact(contact),
                              onToggleFavorite: () => _handleToggleFavorite(contact),
                              onDelete: () => _confirmDelete(context, contact),
                              onMore: () => _showContactOptions(context, contact),
                              onLongPress: () => _showContactOptions(context, contact),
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