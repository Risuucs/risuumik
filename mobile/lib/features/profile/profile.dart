class Profile {
  const Profile({
    required this.username,
    required this.tagCode,
    required this.level,
  });

  factory Profile.fromMap(Map<String, dynamic> map) => Profile(
        username: map['username'] as String,
        tagCode: map['tag_code'] as String,
        level: map['level'] as int,
      );

  final String username;

  /// Sudah berawalan `#`, contoh `#4177353`.
  final String tagCode;
  final int level;

  /// Huruf awal username (kapital) untuk avatar.
  String get initial {
    final name = username.trim();
    if (name.isEmpty) return '?';
    return String.fromCharCode(name.runes.first).toUpperCase();
  }
}
