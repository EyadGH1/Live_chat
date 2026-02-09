import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:namer_app/api_config.dart';
import 'package:namer_app/models/chat.dart';
import 'package:namer_app/models/contact.dart';
import 'package:namer_app/services/auth_service.dart';

class ContactService {
  final AuthService _authService = AuthService();

  // Send a contact request to a user by username
  // Send a contact request to a user by username
  Future<String> sendContactRequest(String username) async {
    final String requestId = "REQ-CNT-${DateTime.now().millisecondsSinceEpoch}";
    print("[ContactService] [$requestId] Initiating contact request for username: '$username'");

    try {
      // Input Sanitization (Enterprise Security)
      if (username.contains(RegExp(r'[<>;]'))) {
         print("[ContactService] [$requestId] SECURITY WARNING: Potential injection detected in username.");
         throw Exception("Invalid characters in username.");
      }

      final user = await _authService.getUser();
      if (user == null) {
        print("[ContactService] [$requestId] Authentication failure: No active session.");
        throw Exception('User session not found');
      }

      // Metric: Track API latency
      final stopwatch = Stopwatch()..start();

      final url = Uri.parse('${ApiConfig.baseUrl}/contacts/request');

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'senderId': user.id,
          'username': username,
          'meta': {
            'timestamp': DateTime.now().toIso8601String(),
            'platform': 'mobile_client_v1'
          }
        }),
      );

      stopwatch.stop();
      print("[ContactService] [$requestId] API Response received in ${stopwatch.elapsedMilliseconds}ms. Code: ${response.statusCode}");

      final responseBody = jsonDecode(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        print("[ContactService] [$requestId] Success: ${responseBody['message']}");
        return responseBody['message'] ?? 'Contact request sent';
      } else if (response.statusCode == 400) {
        print("[ContactService] [$requestId] Bad Request: ${responseBody['message']}");
        // Handle specific error cases
        throw Exception(responseBody['message'] ?? 'Bad request');
      } else if (response.statusCode == 404) {
        print("[ContactService] [$requestId] Not Found: User '$username' does not exist.");
        throw Exception('User not found');
      } else {
        print("[ContactService] [$requestId] Generic Failure: ${responseBody['message']}");
        throw Exception(responseBody['message'] ?? 'Failed to send request');
      }
    } catch (e) {
      print("[ContactService] [$requestId] CRITICAL ERROR: $e");
      throw Exception('Connection error: $e');
    }
  }

  Future<List<ContactModel>> getContacts() async {
    final String fetchId = "FETCH-CNT-${DateTime.now().microsecond}";
    try {
      final user = await _authService.getUser();
      if (user == null) throw Exception('User session not found');

      print("[ContactService] [$fetchId] Retrieving contact list for user: ${user.id}");

      final url =
          Uri.parse('${ApiConfig.baseUrl}/contacts/get_contacts/${user.id}');

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final List<dynamic> jsonList = jsonDecode(response.body);
        
        // Data Integrity: Validate list constraints
        if (jsonList.length > 500) {
            print("[ContactService] [$fetchId] Performance Warning: Large contact list detected (${jsonList.length} items).");
        }

        final contacts = jsonList.map((json) => ContactModel.fromJson(json)).toList();
        print("[ContactService] [$fetchId] Successfully parsed ${contacts.length} contacts.");
        return contacts;
      } else {
        final errorBody = jsonDecode(response.body);
        print("[ContactService] [$fetchId] Failed to load contacts. Code: ${response.statusCode}");
        throw Exception(errorBody['message'] ?? 'Failed to load contacts');
      }
    } catch (e) {
      print("[ContactService] [$fetchId] Error: $e");
      throw Exception('Connection error: $e');
    }
  }

  Future<List<ContactModel>> getContactRequests() async {
    try {
      final user = await _authService.getUser();
      if (user == null) throw Exception('User session not found');

      final url =
          Uri.parse('${ApiConfig.baseUrl}/contacts/requests/${user.id}');

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final List<dynamic> jsonList = jsonDecode(response.body);
        return jsonList.map((json) => ContactModel.fromJson(json)).toList();
      } else {
        final errorBody = jsonDecode(response.body);
        throw Exception(errorBody['message'] ?? 'Failed to load requests');
      }
    } catch (e) {
      throw Exception('Connection error: $e');
    }
  }

  // Fetch requests sent by the current user
  Future<List<ContactModel>> getSentContactRequests() async {
    final String fetchId = "FETCH-SENT-${DateTime.now().microsecond}";
    try {
      final user = await _authService.getUser();
      if (user == null) throw Exception('User session not found');

      print("[ContactService] [$fetchId] Fetching sent requests for user: ${user.id}");

      final url =
          Uri.parse('${ApiConfig.baseUrl}/contacts/sent_requests/${user.id}');

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final List<dynamic> jsonList = jsonDecode(response.body);
        
        // Log count for debugging
        print("[ContactService] [$fetchId] Parsed ${jsonList.length} sent requests.");
        
        return jsonList.map((json) => ContactModel.fromJson(json)).toList();
      } else {
        final errorBody = jsonDecode(response.body);
        print("[ContactService] [$fetchId] Failed to load sent requests. Code: ${response.statusCode}");
        throw Exception(errorBody['message'] ?? 'Failed to load sent requests');
      }
    } catch (e) {
      print("[ContactService] [$fetchId] Error: $e");
      throw Exception('Connection error: $e');
    }
  }

  /// Respond to a contact request
  Future<String> respondToRequest({
    required String requesterId,
    required String action,
  }) async {
    try {
      final user = await _authService.getUser();
      if (user == null) throw Exception('User session not found');

      if (!['accept', 'reject'].contains(action)) {
        throw Exception('Invalid action. Use "accept" or "reject"');
      }

      final url = Uri.parse('${ApiConfig.baseUrl}/contacts/respond');

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'requesterId': requesterId,
          'receiverId': user.id,
          'action': action,
        }),
      );

      final responseBody = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return responseBody['message'] ?? 'Request processed';
      } else if (response.statusCode == 404) {
        throw Exception('Request not found');
      } else {
        throw Exception(
            responseBody['message'] ?? 'Failed to respond to request');
      }
    } catch (e) {
      throw Exception('Connection error: $e');
    }
  }

  // Accept a contact request
  Future<void> acceptRequest(String requesterId) async {
    await respondToRequest(
      requesterId: requesterId,
      action: 'accept',
    );
  }

  // Reject a contact request
  Future<void> rejectRequest(String requesterId) async {
    await respondToRequest(
      requesterId: requesterId,
      action: 'reject',
    );
  }

  Future<ChatModel> startChatWithContact(String contactId) async {
    try {
      final user = await _authService.getUser();
      if (user == null) throw Exception('User session not found');

      final url = Uri.parse('${ApiConfig.baseUrl}/chats/start_chat');

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'userId': user.id,
          'contactId': contactId,
        }),
      );

      final responseBody = jsonDecode(response.body);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return ChatModel.fromJson(data, currentUserId: user.id);
      } else if (response.statusCode == 403) {
        throw Exception('Not in your contacts');
      } else {
        throw Exception(responseBody['message'] ?? 'Failed to start chatt');
      }
    } catch (e) {
      throw Exception('Connection error: $e');
    }
  }

  Future<void> updateContactStatus(
      String contactId, Map<String, dynamic> data) async {
    try {
      final url = Uri.parse('${ApiConfig.baseUrl}/contacts/$contactId/status');
      final response = await http.patch(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(data),
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to update contact');
      }
    } catch (e) {
      throw Exception('Connection error: $e');
    }
  }

  Future<void> deleteContact(String contactId) async {
    try {
      final user = await _authService.getUser();
      if (user == null) throw Exception('User session not found');

      final url = Uri.parse('${ApiConfig.baseUrl}/contacts/$contactId');
      final response = await http.delete(
        url,
        body: jsonEncode({"userId": user.id}),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to delete contact');
      }
    } catch (e) {
      throw Exception('Connection error: $e');
    }
  }
}
