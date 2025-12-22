class ChatModel {
  final String id;
  final String name;
  final String type;
  final bool isGroup;
  final String? joinCode;
  final List<Member>? members;
  LastMessage? lastMessage;
  final DateTime? updatedAt;
  bool isTyping;
  int unreadCount;
  bool isFavorite;
  bool isArchived;

  ChatModel({
    required this.id,
    required this.name,
    required this.type,
    this.isGroup = false,
    this.joinCode,
    this.members,
    this.lastMessage,
    this.updatedAt,
    this.isTyping = false,
    this.unreadCount = 0,
    this.isFavorite = false,
    this.isArchived = false,
  });

  factory ChatModel.fromJson(Map<String, dynamic> json,
      {String? currentUserId}) {
    // 1. If it's a Group, use the group name.
    String displayName = json['name'] ?? '';

    // 2. If it's a DM, find the OTHER person's name.
    if (!json['isGroup'] && displayName.isEmpty && json['members'] != null) {
      final membersList = json['members'] as List;

      try {
        // Look for the member whose ID does NOT match yours.
        final otherMember = membersList.firstWhere(
          (m) {
            final mId = m is Map ? (m['_id'] ?? m['id']) : m;
            return mId.toString() != currentUserId;
          },
          orElse: () => null,
        );

        if (otherMember != null && otherMember is Map) {
          displayName = otherMember['username'] ?? 'User';
        } else if (displayName.isEmpty) {
          displayName = "Saved Messages"; // Fallback if you are the only member
        }
      } catch (e) {
        displayName = 'Chat';
      }
    }

    return ChatModel(
      id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
      name: displayName.isEmpty ? 'Unknown' : displayName,
      type: json['type'] ?? 'chat',
      isGroup: json['isGroup'] ?? false,
      joinCode: json['joinCode'],
      members: json['members'] != null
          ? (json['members'] as List).map((m) => Member.fromJson(m)).toList()
          : null,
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
}

class Member {
  final String id;
  final String username;

  Member({required this.id, required this.username});

  factory Member.fromJson(dynamic json) {
    // Changed to dynamic to allow String or Map
    // 1. Handle if the server sent just a String ID
    if (json is String) {
      return Member(id: json, username: 'User');
    }

    // 2. Handle if the server sent a populated Map
    if (json is Map<String, dynamic>) {
      return Member(
        id: (json['_id'] ?? json['id'] ?? '').toString(),
        username: (json['username'] ?? 'Unknown').toString(),
      );
    }

    // 3. Fallback for unexpected data
    return Member(id: '', username: 'Unknown');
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

  factory LastMessage.fromJson(Map<String, dynamic> json) {
    return LastMessage(
      id: (json['_id'] ?? '').toString(),
      text: (json['text'] ?? '').toString(),
      // Handle if sender is a Map (populated) or a String (ID)
      sender: json['sender'] is Map
          ? (json['sender']['username']?.toString() ?? 'Unknown')
          : (json['sender']?.toString() ?? 'Unknown'),
      status: (json['status'] ?? 'sent').toString(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}