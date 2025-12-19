class ChatModel {
  final String id;
  final bool isGroup;
  final String name;
  final String? joinCode;
  final List<Member> members;
  final LastMessage? lastMessage;
  final DateTime updatedAt;

  ChatModel({
    required this.id,
    required this.isGroup,
    required this.name,
    this.joinCode,
    required this.members,
    this.lastMessage,
    required this.updatedAt,
  });

  factory ChatModel.fromJson(Map<String, dynamic> json) {
    return ChatModel(
      id: json['_id'],
      isGroup: json['isGroup'],
      name: json['name'],
      joinCode: json['joinCode'],
      members: (json['members'] as List)
          .map((member) => Member.fromJson(member))
          .toList(),
      lastMessage: json['lastMessage'] != null
          ? LastMessage.fromJson(json['lastMessage'])
          : null,
      updatedAt: DateTime.parse(json['updatedAt']),
    );
  }
}

class Member {
  final String id;
  final String username;

  Member({
    required this.id,
    required this.username,
  });

  factory Member.fromJson(Map<String, dynamic> json) {
    return Member(
      id: json['_id'],
      username: json['username'],
    );
  }
}

class LastMessage {
  final String id;
  final String text;
  final String sender;
  final DateTime createdAt;

  LastMessage({
    required this.id,
    required this.text,
    required this.sender,
    required this.createdAt,
  });

  factory LastMessage.fromJson(Map<String, dynamic> json) {
    return LastMessage(
      id: json['_id'],
      text: json['text'],
      sender: json['sender'],
      createdAt: DateTime.parse(json['createdAt']),
    );
  }
}