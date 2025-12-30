import 'package:flutter/material.dart';
import 'package:namer_app/models/contact.dart';
import 'package:namer_app/services/auth_service.dart';
import 'package:namer_app/services/contacts_service.dart';
import 'package:namer_app/theme/app_colors.dart';

class RequestsScreen extends StatefulWidget {
  const RequestsScreen({super.key});

  @override
  State<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends State<RequestsScreen> {
  final ContactService _contactService = ContactService();
  final AuthService _authService = AuthService();

  List<ContactModel> _requests = [];
  String? _currentUserId;
  bool _isLoading = true;
  final Set<String> _processingRequests = {}; // Track which requests are being processed

  @override
  void initState() {
    super.initState();
    _loadRequests();
  }

  Future<void> _loadRequests() async {
    setState(() => _isLoading = true);
    try {
      final user = await _authService.getUser();
      final requests = await _contactService.getContactRequests();
      
      if (mounted) {
        setState(() {
          _currentUserId = user?.id;
          _requests = requests;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showSnackBar('Failed to load requests: $e', isError: true);
      }
    }
  }

  Future<void> _acceptRequest(ContactModel request) async {
    if (_processingRequests.contains(request.id)) return;

    setState(() => _processingRequests.add(request.id));

    try {
      await _contactService.acceptRequest(request.contact.id);
      
      if (mounted) {
        _showSnackBar('Contact request accepted');
        
        // Remove from list
        setState(() {
          _requests.removeWhere((r) => r.id == request.id);
          _processingRequests.remove(request.id);
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _processingRequests.remove(request.id));
        _showSnackBar('Failed to accept request: $e', isError: true);
      }
    }
  }

  Future<void> _rejectRequest(ContactModel request) async {
    if (_processingRequests.contains(request.id)) return;

    setState(() => _processingRequests.add(request.id));

    try {
      await _contactService.rejectRequest(request.contact.id);
      
      if (mounted) {
        _showSnackBar('Contact request rejected');
        
        // Remove from list
        setState(() {
          _requests.removeWhere((r) => r.id == request.id);
          _processingRequests.remove(request.id);
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _processingRequests.remove(request.id));
        _showSnackBar('Failed to reject request: $e', isError: true);
      }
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppDarkBackground,
      appBar: AppBar(
        backgroundColor: AppDarkBackground,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Contact Requests',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: AppPrimaryColor),
              )
            : _requests.isEmpty
                ? _buildEmptyState()
                : RefreshIndicator(
                    onRefresh: _loadRequests,
                    color: AppPrimaryColor,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(20),
                      itemCount: _requests.length,
                      itemBuilder: (context, index) {
                        final request = _requests[index];
                        return _buildRequestTile(request);
                      },
                    ),
                  ),
      ),
    );
  }

  Widget _buildRequestTile(ContactModel request) {
    final isProcessing = _processingRequests.contains(request.id);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),  
        border: Border.all(
          color: AppPrimaryColor.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // User info
          Row(
            children: [
              CircleAvatar(
                backgroundColor: AppPrimaryColor,
                radius: 24,
                child: Text(
                  request.contact.username[0].toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.contact.username,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      request.contact.email,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.5),
                        fontSize: 13,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 16),
          
          // Action buttons
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: isProcessing ? null : () => _acceptRequest(request),
                  icon: isProcessing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check, size: 20),
                  label: const Text('Accept'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppPrimaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    disabledBackgroundColor: AppPrimaryColor.withOpacity(0.5),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: isProcessing ? null : () => _rejectRequest(request),
                  icon: const Icon(Icons.close, size: 20),
                  label: const Text('Reject'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    foregroundColor: AppErrorColor,
                    side: const BorderSide(color: AppErrorColor, width: 1.5),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    disabledBackgroundColor: Colors.transparent,
                    disabledForegroundColor: AppErrorColor.withOpacity(0.5),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.inbox_outlined,
              size: 80,
              color: Colors.white.withOpacity(0.3),
            ),
            const SizedBox(height: 24),
            Text(
              'No pending requests',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 20,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'When someone sends you a contact request, it will appear here',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withOpacity(0.4),
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}