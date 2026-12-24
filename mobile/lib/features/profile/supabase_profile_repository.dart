import 'package:supabase_flutter/supabase_flutter.dart';

import 'profile.dart';
import 'profile_repository.dart';

class SupabaseProfileRepository implements ProfileRepository {
  SupabaseProfileRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Profile> fetch(String userId) async {
    final row = await _client
        .from('profiles')
        .select('username, tag_code, level')
        .eq('id', userId)
        .single();
    return Profile.fromMap(row);
  }
}
