abstract class AuthRepository {
  /// ID user yang sedang masuk; null bila tamu.
  String? get currentUserId;

  /// Perubahan sesi (ID user, atau null saat keluar).
  Stream<String?> userIdChanges();

  Future<void> signIn({required String email, required String password});

  /// false = akun dibuat tetapi tidak ada sesi (konfirmasi email menyala).
  Future<bool> signUp({
    required String username,
    required String email,
    required String password,
  });

  Future<void> signOut();
}
