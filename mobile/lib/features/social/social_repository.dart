import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../auth/providers.dart';
import '../profile/reading_stats.dart';
import 'social.dart';

abstract class SocialRepository {
  /// null bila nomor tidak ada.
  Future<PublicProfile?> profileByNumber(int number);
  Future<ReadingStats> publicStats(String userId);
  Future<List<Member>> search(String query);
  Future<List<Member>> connections(
      String userId, ConnectionKind kind, int offset);
  Future<void> follow(String followerId, String followingId);
  Future<void> unfollow(String followerId, String followingId);
}

class SupabaseSocialRepository implements SocialRepository {
  SupabaseSocialRepository(this._client);

  final SupabaseClient _client;

  Future<List<Map<String, dynamic>>> _rows(
      String function, Map<String, dynamic> params) async {
    final rows =
        await _client.rpc<List<dynamic>>(function, params: params);
    return rows.cast<Map<String, dynamic>>();
  }

  @override
  Future<PublicProfile?> profileByNumber(int number) async {
    final rows = await _rows('get_profile_by_tag', {'p_number': number});
    return rows.isEmpty ? null : PublicProfile.fromMap(rows.first);
  }

  @override
  Future<ReadingStats> publicStats(String userId) async {
    final row = (await _rows(
            'get_public_reading_stats', {'p_user_id': userId}))
        .first;
    return ReadingStats(
      chapters: row['chapters'] as int,
      comics: row['comics'] as int,
      minutes: row['minutes'] as int,
    );
  }

  @override
  Future<List<Member>> search(String query) async {
    final rows = await _rows(
        'search_members', {'p_query': query, 'p_limit': kSearchLimit});
    return rows.map(Member.fromMap).toList();
  }

  @override
  Future<List<Member>> connections(
      String userId, ConnectionKind kind, int offset) async {
    final rows = await _rows('list_connections', {
      'p_user_id': userId,
      'p_kind': kind.name,
      'p_limit': kConnectionPage,
      'p_offset': offset,
    });
    return rows.map(Member.fromMap).toList();
  }

  @override
  Future<void> follow(String followerId, String followingId) async {
    await _client
        .from('user_follows')
        .insert({'follower_id': followerId, 'following_id': followingId});
  }

  @override
  Future<void> unfollow(String followerId, String followingId) async {
    await _client
        .from('user_follows')
        .delete()
        .eq('follower_id', followerId)
        .eq('following_id', followingId);
  }
}

/// Di-override di `main` dan di tes.
final socialRepositoryProvider = Provider<SocialRepository>(
    (ref) => throw UnimplementedError('socialRepositoryProvider'));

/// Dimuat ulang saat ganti akun karena tombol relasi bergantung pada akun.
final publicProfileProvider =
    FutureProvider.autoDispose.family<PublicProfile?, int>((ref, number) {
  ref.watch(userIdProvider);
  return ref.watch(socialRepositoryProvider).profileByNumber(number);
});

final publicStatsProvider =
    FutureProvider.autoDispose.family<ReadingStats, String>((ref, userId) {
  return ref.watch(socialRepositoryProvider).publicStats(userId);
});
