import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/error_messages.dart';
import 'profile.dart';

abstract class ProfileRepository {
  Future<Profile> fetch(String userId);
}

class SupabaseProfileRepository implements ProfileRepository {
  SupabaseProfileRepository(this._client);

  final SupabaseClient _client;

  static const _columns =
      'id, username, tag_code, avatar_url, exp, level, likes_count, streak_days';

  @override
  Future<Profile> fetch(String userId) async {
    try {
      final row = await _client
          .from('profiles')
          .select(_columns)
          .eq('id', userId)
          .maybeSingle();
      if (row == null) {
        throw const AppFailure('Profil belum ditemukan. Coba lagi.');
      }
      return Profile.fromMap(row);
    } on AppFailure {
      rethrow;
    } catch (e) {
      throw AppFailure(messageFor(e));
    }
  }
}
