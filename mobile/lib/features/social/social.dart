/// Aturan murni ikuti/teman dan alamat profil; port dari
/// `web/src/lib/social.ts`. Tanpa widget.
library;

/// Batas hasil pencarian dan ukuran halaman daftar koneksi.
const kSearchLimit = 20;
const kConnectionPage = 50;

/// Nilai `p_kind` di `list_connections`.
enum ConnectionKind { followers, following, friends }

({String label, bool primary}) followState(bool iFollow, bool followsMe) {
  if (iFollow) {
    return (label: followsMe ? 'Teman' : 'Mengikuti', primary: false);
  }
  return (label: followsMe ? 'Ikuti Balik' : 'Ikuti', primary: true);
}

/// `/u/:nomor`: bilangan bulat positif tanpa nol di depan.
int? tagNumber(String text) =>
    RegExp(r'^[1-9][0-9]{0,8}$').hasMatch(text) ? int.parse(text) : null;

/// Alamat profil dari `tag_code` (`#7`); null bila tidak sah.
String? profileHref(String? tag) {
  if (tag == null || !tag.startsWith('#')) return null;
  final number = tagNumber(tag.substring(1));
  return number == null ? null : '/u/$number';
}

/// Pesan untuk galat mengikuti; null berarti dianggap berhasil.
/// [code] dan [message] dari `PostgrestException`.
String? followError(String? code, String message) {
  // 23505: sudah diikuti dari perangkat lain.
  if (code == '23505') return null;
  if (message.contains('ikuti_terlalu_sering')) {
    return 'Terlalu sering mengikuti. Coba lagi nanti.';
  }
  return 'Gagal. Coba lagi.';
}

class Member {
  const Member({
    required this.id,
    required this.username,
    required this.handle,
    required this.tagCode,
    this.avatarUrl,
    this.level = 1,
    this.isDeveloper = false,
    this.iFollow = false,
    this.followsMe = false,
  });

  factory Member.fromMap(Map<String, dynamic> map) => Member(
        id: map['id'] as String,
        username: map['username'] as String,
        handle: map['handle'] as String,
        tagCode: map['tag_code'] as String,
        avatarUrl: map['avatar_url'] as String?,
        level: map['level'] as int,
        isDeveloper: map['is_developer'] as bool? ?? false,
        iFollow: map['i_follow'] as bool? ?? false,
        followsMe: map['follows_me'] as bool? ?? false,
      );

  final String id;
  final String username;
  final String handle;

  /// Sudah berawalan `#`.
  final String tagCode;
  final String? avatarUrl;
  final int level;
  final bool isDeveloper;
  final bool iFollow;
  final bool followsMe;

  Member withFollow(bool value) => Member(
        id: id,
        username: username,
        handle: handle,
        tagCode: tagCode,
        avatarUrl: avatarUrl,
        level: level,
        isDeveloper: isDeveloper,
        iFollow: value,
        followsMe: followsMe,
      );
}

/// Baris `get_profile_by_tag`.
class PublicProfile {
  const PublicProfile({
    required this.member,
    required this.exp,
    required this.createdAt,
    required this.followers,
    required this.following,
    required this.friends,
  });

  factory PublicProfile.fromMap(Map<String, dynamic> map) => PublicProfile(
        member: Member.fromMap(map),
        exp: map['exp'] as int,
        createdAt: DateTime.parse(map['created_at'] as String).toUtc(),
        followers: map['followers'] as int,
        following: map['following'] as int,
        friends: map['friends'] as int,
      );

  final Member member;
  final int exp;
  final DateTime createdAt;
  final int followers;
  final int following;
  final int friends;
}
