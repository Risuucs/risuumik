class ChatAuthor {
  const ChatAuthor({required this.username, this.avatarUrl});

  final String username;
  final String? avatarUrl;

  /// Huruf awal username (kapital) untuk avatar.
  String get initial {
    final name = username.trim();
    if (name.isEmpty) return '?';
    return String.fromCharCode(name.runes.first).toUpperCase();
  }
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.userId,
    required this.content,
    required this.createdAt,
    required this.author,
  });

  factory ChatMessage.fromMap(Map<String, dynamic> map) {
    final profile = map['profiles'] as Map<String, dynamic>?;
    return ChatMessage(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      content: map['content'] as String,
      createdAt: DateTime.parse(map['created_at'] as String).toUtc(),
      author: ChatAuthor(
        username: profile?['username'] as String? ?? 'Pembaca',
        avatarUrl: profile?['avatar_url'] as String?,
      ),
    );
  }

  final String id;
  final String userId;
  final String content;

  /// UTC, waktu dari server.
  final DateTime createdAt;
  final ChatAuthor author;
}
