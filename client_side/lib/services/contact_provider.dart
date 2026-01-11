import 'package:flutter/material.dart';
import 'package:namer_app/models/contact.dart';
import 'package:namer_app/services/contacts_service.dart';

typedef ContactId = String;

/// Provider responsible for managing contacts and contact requests
class ContactProvider extends ChangeNotifier {
  final ContactService _contactService = ContactService();

  List<ContactModel> _contacts = [];
  List<ContactModel> _pendingRequests = [];
  bool _isLoading = false;

  // Public getters

  List<ContactModel> get contacts => _contacts;
  List<ContactModel> get pendingRequests => _pendingRequests;
  int get pendingCount => _pendingRequests.length;
  bool get isLoading => _isLoading;

  bool get hasContacts => _contacts.isNotEmpty;
  bool get hasPendingRequests => _pendingRequests.isNotEmpty;

  // Lifecycle

  /// Called when the app starts
  Future<void> init() async {
    _setLoading(true);
    await Future.wait([
      fetchContacts(),
      fetchPendingRequests(),
    ]);
    _setLoading(false);
  }

  /// Clears all contact data when user logs out
  void logout() {
    _contacts = [];
    _pendingRequests = [];
    _isLoading = false;
    notifyListeners();
  }

  // Fetch operations

  Future<void> fetchContacts() async {
    _contacts = await _contactService.getContacts();
    notifyListeners();
  }

  Future<void> fetchPendingRequests() async {
    _pendingRequests = await _contactService.getContactRequests();
    notifyListeners();
  }

  // Contact requests

  Future<void> sendRequest(String username) async {
    await _contactService.sendContactRequest(username);
  }

  void addPendingRequest(ContactModel request) {
    if (!_pendingRequests.any((r) => r.id == request.id)) {
      _pendingRequests.insert(0, request);
      notifyListeners();
    }
  }

  void removePendingRequest(ContactId requestId) {
    _pendingRequests.removeWhere((r) => r.id == requestId);
    notifyListeners();
  }

  // Accept / Reject logic

  Future<void> acceptRequest(ContactModel request) async {
    await _contactService.acceptRequest(request.contact.id);
    removePendingRequest(request.id);
    await fetchContacts();
  }

  Future<void> rejectRequest(ContactModel request) async {
    await _contactService.rejectRequest(request.requesterId);
    removePendingRequest(request.id);
  }

  // Contact management

  Future<void> deleteContact(ContactId contactId) async {
    await _contactService.deleteContact(contactId);
    _contacts.removeWhere((c) => c.contact.id == contactId);
    notifyListeners();
  }

  void addAcceptedContact(ContactModel newFriend) {
    if (!_contacts.any((c) => c.contact.id == newFriend.contact.id)) {
      _contacts.insert(0, newFriend);
      notifyListeners();
    }
  }

  Future<void> toggleFavorite(ContactModel contact) async {
    final bool newStatus = !contact.isFavorite;

    await _contactService.updateContactStatus(
      contact.id,
      {'isFavorite': newStatus},
    );

    final int index = _contacts.indexWhere((c) => c.id == contact.id);

    if (index != -1) {
      _contacts[index] = contact.copyWith(isFavorite: newStatus);
      notifyListeners();
    }
  }

  // Internal helpers (safe)

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}

//Extensions

extension ContactProviderExtensions on ContactProvider {
  /// Convenience helper for UI
  bool get isIdle => !isLoading;
}
