class Message {
  final int?     id;
  final String   content;
  final bool     isUser;
  final DateTime timestamp;

  const Message({
    this.id,
    required this.content,
    required this.isUser,
    required this.timestamp,
  });

  factory Message.user(String content) => Message(
        content:   content,
        isUser:    true,
        timestamp: DateTime.now(),
      );

  factory Message.bot(String content) => Message(
        content:   content,
        isUser:    false,
        timestamp: DateTime.now(),
      );

  factory Message.fromJson(Map<String, dynamic> json) => Message(
        id:        json['id'] as int?,
        content:   json['content'] as String? ?? '',
        isUser:    (json['role'] as String?) == 'user',
        timestamp: json['createdAt'] != null
            ? DateTime.parse(json['createdAt'] as String)
            : DateTime.now(),
      );
}
