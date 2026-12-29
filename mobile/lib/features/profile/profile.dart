import '../level/level.dart';

export '../level/level.dart' show kExpPerLevel;

/// EXP per level pet; sama dengan `c_pet_per_level` di `0012_exp_gelar.sql`.
const kPetExpPerLevel = 500;

class Profile {
  const Profile({
    required this.username,
    required this.tagCode,
    required this.avatarUrl,
    required this.exp,
    required this.level,
    required this.streakDays,
    required this.petName,
    required this.petLevel,
    required this.petExp,
    required this.createdAt,
    this.handle = '',
    this.isDeveloper = false,
  });

  factory Profile.fromMap(Map<String, dynamic> map) => Profile(
        username: map['username'] as String,
        tagCode: map['tag_code'] as String,
        avatarUrl: map['avatar_url'] as String?,
        exp: map['exp'] as int,
        level: map['level'] as int,
        streakDays: map['streak_days'] as int,
        petName: map['pet_name'] as String,
        petLevel: map['pet_level'] as int,
        petExp: map['pet_exp'] as int,
        createdAt: DateTime.parse(map['created_at'] as String).toUtc(),
        handle: map['handle'] as String? ?? '',
        isDeveloper: map['is_developer'] as bool? ?? false,
      );

  final String username;

  /// Sudah berawalan `#`, contoh `#4177353`.
  final String tagCode;
  final String? avatarUrl;
  final int exp;
  final int level;
  final int streakDays;
  final String petName;
  final int petLevel;
  final int petExp;
  final DateTime createdAt;

  /// @username tanpa `@`; kosong bila tidak dibaca.
  final String handle;

  /// Hanya diubah lewat SQL Editor; klien tidak boleh menulisnya.
  final bool isDeveloper;

  /// EXP akun di dalam level berjalan (0 sampai 99).
  int get expInLevel => exp % kExpPerLevel;

  /// EXP pet di dalam level berjalan (0 sampai 499).
  int get petExpInLevel => petExp % kPetExpPerLevel;

  /// Huruf awal username (kapital) untuk avatar.
  String get initial {
    final name = username.trim();
    if (name.isEmpty) return '?';
    return String.fromCharCode(name.runes.first).toUpperCase();
  }

  /// `@handle #nomor`; hanya nomor bila handle tidak ada.
  String get handleTag => handle.isEmpty ? tagCode : '@$handle $tagCode';

  Profile copyWith({
    String? username,
    String? handle,
    String? petName,
    String? avatarUrl,
  }) =>
      Profile(
        username: username ?? this.username,
        tagCode: tagCode,
        avatarUrl: avatarUrl ?? this.avatarUrl,
        exp: exp,
        level: level,
        streakDays: streakDays,
        petName: petName ?? this.petName,
        petLevel: petLevel,
        petExp: petExp,
        createdAt: createdAt,
        handle: handle ?? this.handle,
        isDeveloper: isDeveloper,
      );
}
