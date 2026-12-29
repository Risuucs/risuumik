import 'profile.dart';

/// Satu-satunya kolom `profiles` yang boleh ditulis klien. `level` dihitung
/// trigger database (`0013`).
const kEditableProfileColumns = {'username', 'handle', 'avatar_url', 'pet_name'};

abstract class ProfileRepository {
  Future<Profile> fetch(String userId);

  Future<void> updateUsername(String userId, String username);
  Future<void> updatePetName(String userId, String petName);
  Future<void> updateAvatarUrl(String userId, String url);
}
