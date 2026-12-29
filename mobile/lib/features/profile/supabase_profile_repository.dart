import 'package:supabase_flutter/supabase_flutter.dart';

import 'profile.dart';
import 'profile_repository.dart';

class SupabaseProfileRepository implements ProfileRepository {
  SupabaseProfileRepository(this._client);

  final SupabaseClient _client;

  static const _columns = 'username, tag_code, avatar_url, exp, level, '
      'streak_days, pet_name, pet_level, pet_exp, created_at, handle, '
      'is_developer';

  @override
  Future<Profile> fetch(String userId) async {
    final row = await _client
        .from('profiles')
        .select(_columns)
        .eq('id', userId)
        .single();
    return Profile.fromMap(row);
  }

  @override
  Future<void> updateUsername(String userId, String username) =>
      _update(userId, 'username', username);

  @override
  Future<void> updatePetName(String userId, String petName) =>
      _update(userId, 'pet_name', petName);

  @override
  Future<void> updateAvatarUrl(String userId, String url) =>
      _update(userId, 'avatar_url', url);

  Future<void> _update(String userId, String column, String value) async {
    assert(kEditableProfileColumns.contains(column), column);
    await _client.from('profiles').update({column: value}).eq('id', userId);
  }
}
