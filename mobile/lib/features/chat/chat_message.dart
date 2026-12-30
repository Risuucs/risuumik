/// Kolom `profiles` yang dibaca chat dan komentar.
const kAuthorColumns =
    'profiles(username, avatar_url, level, is_developer, handle, tag_code)';

class ChatAuthor {
  const ChatAuthor({
    required this.username,
    this.avatarUrl,
    this.level,
    this.isDeveloper = false,
    this.handle,
    this.tagCode,
  });

  final String username;
  final String? avatarUrl;
  final int? level;
  final bool isDeveloper;
  final String? handle;

  /// Sudah berawalan `#`.
  final String? tagCode;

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
    this.replyToId,
    this.isPinned = false,
  });

  factory ChatMessage.fromMap(Map<String, dynamic> map) {
    final profile = map['profiles'] as Map<String, dynamic>?;
    return ChatMessage(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      content: map['content'] as String,
      createdAt: DateTime.parse(map['created_at'] as String).toUtc(),
      replyToId: map['reply_to_id'] as String?,
      isPinned: map['is_pinned'] == true,
      author: ChatAuthor(
        username: profile?['username'] as String? ?? 'Pembaca',
        avatarUrl: profile?['avatar_url'] as String?,
        level: profile?['level'] as int?,
        isDeveloper: profile?['is_developer'] as bool? ?? false,
        handle: profile?['handle'] as String?,
        tagCode: profile?['tag_code'] as String?,
      ),
    );
  }

  final String id;
  final String userId;
  final String content;

  /// UTC, waktu dari server.
  final DateTime createdAt;
  final ChatAuthor author;
  final String? replyToId;
  final bool isPinned;
}
