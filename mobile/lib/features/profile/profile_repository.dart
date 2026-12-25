import 'profile.dart';

abstract class ProfileRepository {
  Future<Profile> fetch(String userId);

  /// Klien hanya boleh mengubah kolom ini: username, pet_name, avatar_url.
  Future<void> updateUsername(String userId, String username);
  Future<void> updatePetName(String userId, String petName);
  Future<void> updateAvatarUrl(String userId, String url);
}
