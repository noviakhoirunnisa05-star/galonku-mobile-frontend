class ChatMessageModel {
  final String id;
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final List<String>? quickReplies;

  ChatMessageModel({
    required this.id,
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.quickReplies,
  });

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) {
    return ChatMessageModel(
      id: (json['id'] ?? DateTime.now().millisecondsSinceEpoch).toString(),
      text: (json['reply'] ?? json['message'] ?? json['text'] ?? '').toString(),
      isUser: json['isUser'] ?? (json['sender'] == 'user'),
      timestamp: json['timestamp'] != null
          ? DateTime.tryParse(json['timestamp'].toString()) ?? DateTime.now()
          : DateTime.now(),
      quickReplies: json['quick_replies'] != null
          ? List<String>.from(json['quick_replies'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'text': text,
      'isUser': isUser,
      'timestamp': timestamp.toIso8601String(),
      if (quickReplies != null) 'quick_replies': quickReplies,
    };
  }
}