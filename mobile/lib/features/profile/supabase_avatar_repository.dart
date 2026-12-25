import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'avatar_repository.dart';

class SupabaseAvatarRepository implements AvatarRepository {
  SupabaseAvatarRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<String> upload(String userId, Uint8List jpeg) async {
    final bucket = _client.storage.from('avatars');
    final path = '$userId/avatar.jpg';
    await bucket.uploadBinary(path, jpeg,
        fileOptions:
            const FileOptions(upsert: true, contentType: 'image/jpeg'));
    return versionedUrl(bucket.getPublicUrl(path), DateTime.now());
  }
}
