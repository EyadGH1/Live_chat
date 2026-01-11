import 'package:flutter/material.dart';
import 'package:namer_app/models/contact.dart';
import 'package:namer_app/services/contacts_service.dart';

class ContactProvider extends ChangeNotifier {
  final ContactService _contactService = ContactService();
  List<ContactModel> _contacts = [];
  List<ContactModel> _pendingRequests = [];
  bool _isLoading = false;

  List<ContactModel> get contacts => _contacts;
  List<ContactModel> get pendingRequests => _pendingRequests;
  int get pendingCount => _pendingRequests.length;
  bool get isLoading => _isLoading;

  //called when the app starts
  Future<void> init() async {
    _isLoading = true;
    notifyListeners();
    await Future.wait([fetchContacts(), fetchPendingRequests()]);
    _isLoading = false;
    notifyListeners();
  }

  void logout() {
    _contacts = [];
    _pendingRequests = [];
    _isLoading = false;

    notifyListeners();
  }

  Future<void> fetchContacts() async {
    print('fetching contacts');
    _contacts = await _contactService.getContacts();
    notifyListeners();
  }

  Future<void> sendRequest(String username) async {
    await _contactService.sendContactRequest(username);
  }

  Future<void> fetchPendingRequests() async {
    _pendingRequests = await _contactService.getContactRequests();
    notifyListeners();
  }

  void addPendingRequest(ContactModel request) {
    if (!_pendingRequests.any((r) => r.id == request.id)) {
      _pendingRequests.insert(0, request);
      notifyListeners();
    }
  }

  // Logic for accepting/rejecting

  void removePendingRequest(String requestId) {
    _pendingRequests.removeWhere((r) => r.id == requestId);
    notifyListeners();
  }

  Future<void> acceptRequest(ContactModel request) async {
    await _contactService.acceptRequest(request.contact.id);
    removePendingRequest(request.id);
    await fetchContacts();
  }

  Future<void> rejectRequest(ContactModel request) async {
    await _contactService.rejectRequest(request.requesterId);
    removePendingRequest(request.id);
  }

  Future<void> deleteContact(String contactId) async {
    await _contactService.deleteContact(contactId);
    _contacts.removeWhere((c) => c.contact.id == contactId);
    notifyListeners();
  }

  void addAcceptedContact(ContactModel newFriend) {
    if (!_contacts.any((c) => c.contact.id == newFriend.contact.id)) {
      _contacts.insert(0, newFriend);
    }

    notifyListeners();
  }

  Future<void> toggleFavorite(ContactModel contact) async {
    final newStatus = !contact.isFavorite;
    await _contactService
        .updateContactStatus(contact.id, {'isFavorite': newStatus});

    // Update the object in our local list
    int index = _contacts.indexWhere((c) => c.id == contact.id);
    if (index != -1) {
      _contacts[index] = contact.copyWith(isFavorite: newStatus);
      notifyListeners();
    }
  }
}
