import 'profile.dart';

/// Satu-satunya kolom `profiles` yang boleh ditulis klien. `level` dihitung
/// trigger database (`0013`).
const kEditableProfileColumns = {'username', 'handle', 'avatar_url', 'pet_name'};

abstract class ProfileRepository {
  Future<Profile> fetch(String userId);

  /// Nama (`username`) dan `handle` disimpan sekaligus: bila handle sudah
  /// dipakai, Nama juga tidak berubah.
  Future<void> updateIdentity(
    String userId, {
    required String username,
    required String handle,
  });
  Future<void> updatePetName(String userId, String petName);
  Future<void> updateAvatarUrl(String userId, String url);
}
