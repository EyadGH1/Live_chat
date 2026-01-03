import 'package:namer_app/models/user.dart';

class ChatModel {
  final String id;
  final String name;
  final bool isGroup;
  final String? profilePicture;
  bool isMessagingDisabled;
  final List<User> members;
  LastMessage? lastMessage;
  final DateTime? updatedAt;
  bool isTyping;
  int unreadCount;
  bool isFavorite;
  bool isArchived;

  ChatModel({
    required this.id,
    required this.name,
    required this.isGroup,
    this.profilePicture,
    this.isMessagingDisabled = false,
    required this.members,
    this.lastMessage,
    this.updatedAt,
    this.isTyping = false,
    this.unreadCount = 0,
    required this.isFavorite,
    required this.isArchived,
  });

  factory ChatModel.fromJson(Map<String, dynamic> json,
      {String? currentUserId}) {
    // Parse members list
    final membersList = json['members'] != null
        ? (json['members'] as List).map((m) => User.fromJson(m)).toList()
        : <User>[];

    // Determine display name
    String displayName = json['name']?.toString() ?? '';

    // For DMs (non-group chats), use the other user's name
    if (!json['isGroup'] && displayName.isEmpty && membersList.isNotEmpty) {
      if (currentUserId != null) {
        try {
          // Find the member who is NOT the current user
          final otherMember = membersList.firstWhere(
            (m) => m.id != currentUserId,
            orElse: () => membersList.first,
          );
          displayName = (otherMember.displayName != null && otherMember.displayName!.isNotEmpty)
              ? otherMember.displayName!
              : otherMember.username;
        } catch (e) {
          displayName = 'Chat';
        }
      } else {
        // If no currentUserId provided, use first member's name
        displayName = membersList.first.username;
      }
    }

    // For group chats, if name is still empty, create a default
    if (json['isGroup'] && displayName.isEmpty) {
      if (membersList.length <= 3) {
        displayName = membersList.map((m) => m.username).join(', ');
      } else {
        displayName =
            '${membersList.take(2).map((m) => m.username).join(', ')} and ${membersList.length - 2} others';
      }
    }

    return ChatModel(
      id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
      name: displayName.isEmpty ? 'Unknown Chat' : displayName,
      isGroup: json['isGroup'] ?? false,
      profilePicture: json['profilePicture']?.toString(),
      members: membersList,
      lastMessage: json['lastMessage'] != null
          ? LastMessage.fromJson(json['lastMessage'])
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString())
          : null,
      isTyping: false,
      unreadCount: 0,
      isFavorite: json['isFavorite'] ?? false,
      isArchived: json['isArchived'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'name': name,
      'isGroup': isGroup,
      'profilePicture': profilePicture,
      'members': members.map((m) => m.toJson()).toList(),
      'lastMessage': lastMessage?.toJson(),
      'updatedAt': updatedAt?.toIso8601String(),
      'isFavorite': isFavorite,
      'isArchived': isArchived,
    };
  }

  // Helper method to get chat partner in DM
  User? getChatPartner(String currentUserId) {
    if (isGroup) return null;
    try {
      return members.firstWhere((m) => m.id != currentUserId);
    } catch (e) {
      return null;
    }
  }

  // Create a copy with updated fields
  ChatModel copyWith({
    String? id,
    String? name,
    bool? isGroup,
    String? profilePicture,
    List<User>? members,
    LastMessage? lastMessage,
    DateTime? updatedAt,
    bool? isTyping,
    int? unreadCount,
    bool? isFavorite,
    bool? isArchived,
  }) {
    return ChatModel(
      id: id ?? this.id,
      name: name ?? this.name,
      isGroup: isGroup ?? this.isGroup,
      profilePicture: profilePicture ?? this.profilePicture,
      members: members ?? this.members,
      lastMessage: lastMessage ?? this.lastMessage,
      updatedAt: updatedAt ?? this.updatedAt,
      isTyping: isTyping ?? this.isTyping,
      unreadCount: unreadCount ?? this.unreadCount,
      isFavorite: isFavorite ?? this.isFavorite,
      isArchived: isArchived ?? this.isArchived,
    );
  }
}

class LastMessage {
  final String id;
  final String text;
  final String sender;
  final String status;
  final DateTime createdAt;

  LastMessage({
    required this.id,
    required this.text,
    required this.sender,
    required this.status,
    required this.createdAt,
  });
  LastMessage copyWith({
    String? id,
    String? text,
    String? sender,
    String? status,
    DateTime? createdAt,
  }) {
    return LastMessage(
      id: id ?? this.id,
      text: text ?? this.text,
      sender: sender ?? this.sender,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory LastMessage.fromJson(Map<String, dynamic> json) {
    return LastMessage(
      id: (json['_id'] ?? '').toString(),
      text: (json['text'] ?? '').toString(),
      // Handle if sender is a Map (populated) or a String (ID)
      sender: json['sender'] is Map
          ? (json['sender']['displayName']?.toString() ?? json['sender']['username']?.toString() ?? 'Unknown') // ✨ Priorizar displayName
          : (json['sender']?.toString() ?? 'Unknown'),
      status: (json['status'] ?? 'sent').toString(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'text': text,
      'sender': sender,
      'status': status,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}
