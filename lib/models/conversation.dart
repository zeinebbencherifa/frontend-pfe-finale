class Conversation {
  final int      id;
  final String   title;
  final DateTime updatedAt;
  final DateTime createdAt;
  final String?  lastMessage; // aperçu du dernier message

  const Conversation({
    required this.id,
    required this.title,
    required this.updatedAt,
    required this.createdAt,
    this.lastMessage,
  });

  factory Conversation.fromJson(Map<String, dynamic> json) {
    // Extraire le dernier message depuis la liste si présent
    String? last;
    final msgs = json['messages'] as List<dynamic>?;
    if (msgs != null && msgs.isNotEmpty) {
      last = (msgs.last as Map<String, dynamic>)['content'] as String?;
    }

    return Conversation(
      id:          json['id'] as int,
      title:       json['title'] as String? ?? 'Nouvelle conversation',
      updatedAt:   json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : DateTime.now(),
      createdAt:   json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now(),
      lastMessage: last,
    );
  }
}
