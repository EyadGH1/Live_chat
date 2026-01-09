import 'package:namer_app/models/user.dart';

class ContactModel {
  final String id;
  final String userId;
  final User contact;
  final String status; // 'pending', 'accepted', 'blocked'
  final String requesterId;
  final bool isFavorite;
  final DateTime createdAt;
  final DateTime updatedAt;

  ContactModel({
    required this.id,
    required this.userId,
    required this.contact,
    required this.status,
    required this.requesterId,
    this.isFavorite = false,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ContactModel.fromJson(Map<String, dynamic> json) {
    var userData = json['contactId'] ?? json['contact'] ?? json['requester'];

    return ContactModel(
      id: json['_id']?.toString() ?? '',
      userId: json['userId']?.toString() ?? '',
      contact: User.fromJson(userData is Map<String, dynamic>
          ? userData
          : {
              '_id': userData?.toString() ?? '',
              'username': 'Loading...',
              'email': ''
            }),
      status: json['status']?.toString() ?? 'pending',
      requesterId: json['requester']?.toString() ?? '',
      isFavorite: json['isFavorite'] ?? false,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'userId': userId,
      'contactId': contact.toJson(),
      'status': status,
      'requester': requesterId,
      'isFavorite': isFavorite,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  // Helper to check if current user sent the request
  bool didISendRequest(String currentUserId) {
    return requesterId == currentUserId;
  }

  // Helper to check if this is an incoming request
  bool isIncomingRequest(String currentUserId) {
    return requesterId != currentUserId && status == 'pending';
  }

  // Create a copy with updated fields
  ContactModel copyWith({
    String? id,
    String? userId,
    User? contact,
    String? status,
    String? requesterId,
    bool? isFavorite,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ContactModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      contact: contact ?? this.contact,
      status: status ?? this.status,
      requesterId: requesterId ?? this.requesterId,
      isFavorite: isFavorite ?? this.isFavorite,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
