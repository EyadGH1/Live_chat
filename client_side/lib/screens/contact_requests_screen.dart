
import 'package:flutter/material.dart';
import 'package:namer_app/models/contact.dart';
import 'package:namer_app/services/contact_provider.dart';
import 'package:namer_app/theme/app_colors.dart';
import 'package:provider/provider.dart';

typedef RequestId = String;

/// Screen responsible for handling incoming contact requests.
class RequestsScreen extends StatefulWidget {
  const RequestsScreen({super.key});

  @override
  State<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends State<RequestsScreen> {
  final Set<RequestId> _processingIds = {};

  // Processing helpers

  void _setProcessing(RequestId id, bool processing) {
    setState(() {
      if (processing) {
        _processingIds.add(id);
      } else {
        _processingIds.remove(id);
      }
    });
  }

  bool _isProcessing(RequestId id) {
    return _processingIds.contains(id);
  }

  // Action handlers

  Future<void> _handleAccept(
    ContactProvider provider,
    ContactModel request,
  ) async {
    _setProcessing(request.id, true);
    try {
      await provider.acceptRequest(request);
      if (mounted) {
        _showSnackBar('Request accepted!');
      }
    } catch (_) {
      if (mounted) {
        _showSnackBar('Failed to accept', isError: true);
      }
    } finally {
      if (mounted) {
        _setProcessing(request.id, false);
      }
    }
  }

  Future<void> _handleReject(
    ContactProvider provider,
    ContactModel request,
  ) async {
    _setProcessing(request.id, true);
    try {
      await provider.rejectRequest(request);
      if (mounted) {
        _showSnackBar('Request declined');
      }
    } catch (_) {
      if (mounted) {
        _showSnackBar('Failed to reject', isError: true);
      }
    } finally {
      if (mounted) {
        _setProcessing(request.id, false);
      }
    }
  }

  // UI helpers
  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppErrorColor : Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // Build
  @override
  Widget build(BuildContext context) {
    final contactProvider = context.watch<ContactProvider>();
    final List<ContactModel> requests =
        contactProvider.pendingRequests;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Contact Requests',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () =>
              contactProvider.fetchPendingRequests(),
          child: requests.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.all(20),
                  itemCount: requests.length,
                  itemBuilder: (context, index) {
                    final request = requests[index];
                    return _buildRequestTile(
                      contactProvider,
                      request,
                    );
                  },
                ),
        ),
      ),
    );
  }

  Widget _buildRequestTile(
    ContactProvider provider,
    ContactModel request,
  ) {
    final bool isProcessing =
        _isProcessing(request.id);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        border:
            Border.all(color: Colors.blue.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: Colors.blue,
                child: Text(
                  request.contact.username[0].toUpperCase(),
                  style:
                      const TextStyle(color: Colors.white),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.contact.username,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      request.contact.email,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: isProcessing
                      ? null
                      : () => _handleAccept(
                            provider,
                            request,
                          ),
                  icon: isProcessing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child:
                              CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.check),
                  label: const Text('Accept'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: isProcessing
                      ? null
                      : () => _handleReject(
                            provider,
                            request,
                          ),
                  icon: const Icon(Icons.close),
                  label: const Text('Reject'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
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
      child: Column(
        mainAxisAlignment:
            MainAxisAlignment.center,
        children: [
          Icon(
            Icons.mark_email_read_outlined,
            size: 80,
            color: Colors.grey.withOpacity(0.5),
          ),
          const SizedBox(height: 16),
          const Text(
            'New requests will show up here',
          ),
        ],
      ),
    );
  }
}

//Extensions

extension RequestsScreenExtensions on RequestsScreen {
  /// Screen identifier (useful for analytics/logging)
  String get screenName => 'RequestsScreen';
}
