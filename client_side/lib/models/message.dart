class MessageModel {
  final String id;
  final String senderId;
  final String? senderName;
  final String text;
  final String imageUrl;
  final String timestamp; // For display
  final String rawTimestamp; // For pagination
  String status;

  MessageModel({
    required this.id,
    required this.senderId,
    this.senderName,
    required this.text,
    required this.imageUrl,
    required this.timestamp,
    required this.rawTimestamp,
    required this.status,
  });

  factory MessageModel.fromJson(Map<String, dynamic> json) {
    final rawDate = json['createdAt'] ?? '';
    
    String? name;
    if (json['sender'] is Map) {
      name = json['sender']['displayName'] ?? json['sender']['username'];
    }
    
    return MessageModel(
      id: (json['_id'] ?? '').toString(),
      senderId: json['sender'] is Map 
          ? json['sender']['_id'].toString() 
          : (json['sender'] ?? json['senderId'] ?? '').toString(),
      senderName: name,
      text: (json['text'] ?? '').toString(),
      imageUrl: (json['imageUrl'] ?? '').toString(),
      status: (json['status'] ?? 'sent').toString(),
      rawTimestamp: rawDate,
      timestamp: rawDate.isNotEmpty
          ? DateTime.parse(rawDate).toLocal().toString().substring(11, 16)
          : '',
    );
  }
}
