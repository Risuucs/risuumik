class Profile {
  const Profile({
    required this.id,
    required this.username,
    required this.tagCode,
    required this.avatarUrl,
    required this.exp,
    required this.level,
    required this.likesCount,
    required this.streakDays,
  });

  factory Profile.fromMap(Map<String, dynamic> map) => Profile(
        id: map['id'] as String,
        username: map['username'] as String,
        tagCode: map['tag_code'] as String,
        avatarUrl: map['avatar_url'] as String?,
        exp: map['exp'] as int,
        level: map['level'] as int,
        likesCount: map['likes_count'] as int,
        streakDays: map['streak_days'] as int,
      );

  final String id;
  final String username;

  /// Sudah berawalan `#`, contoh `#4177353`.
  final String tagCode;
  final String? avatarUrl;
  final int exp;
  final int level;
  final int likesCount;
  final int streakDays;

  /// Huruf awal username untuk avatar.
  String get initial {
    final name = username.trim();
    return name.isEmpty ? '?' : String.fromCharCode(name.runes.first).toUpperCase();
  }
}
