import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_repository.dart';

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);

  final SupabaseClient _client;

  GoTrueClient get _auth => _client.auth;

  @override
  String? get currentUserId => _auth.currentUser?.id;

  @override
  Stream<String?> userIdChanges() => _auth.onAuthStateChange
      .map((state) => state.session?.user.id)
      // Gagal refresh token saat offline tidak boleh mematikan stream.
      .handleError((Object _) {});

  @override
  Future<void> signIn({required String email, required String password}) async {
    await _auth.signInWithPassword(email: email, password: password);
  }

  @override
  Future<bool> signUp({
    required String username,
    required String email,
    required String password,
  }) async {
    final response = await _auth.signUp(
      email: email,
      password: password,
      data: {'username': username},
    );
    return response.session != null;
  }

  @override
  Future<void> signOut() async {
    try {
      // Sesi lokal dihapus; panggilan ke server bisa gagal saat offline.
      await _auth.signOut(scope: SignOutScope.local);
    } catch (_) {
      if (_auth.currentSession == null) return;
      rethrow;
    }
  }
}
