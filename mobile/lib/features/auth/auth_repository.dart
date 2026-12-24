import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/error_messages.dart';

abstract class AuthRepository {
  /// ID user yang sedang masuk; null bila tamu.
  String? get currentUserId;

  /// Emit ID user saat ini lebih dulu, lalu tiap perubahan sesi.
  Stream<String?> userIdChanges();

  Future<void> signUp({
    required String username,
    required String email,
    required String password,
  });

  Future<void> signIn({required String email, required String password});

  Future<void> signOut();
}

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);

  final SupabaseClient _client;

  GoTrueClient get _auth => _client.auth;

  @override
  String? get currentUserId => _auth.currentUser?.id;

  @override
  Stream<String?> userIdChanges() async* {
    yield currentUserId;
    yield* _auth.onAuthStateChange.map((s) => s.session?.user.id);
  }

  @override
  Future<void> signUp({
    required String username,
    required String email,
    required String password,
  }) async {
    try {
      final res = await _auth.signUp(
        email: email.trim(),
        password: password,
        data: {'username': username.trim()},
      );
      if (res.session == null) {
        throw const AppFailure('Akun dibuat, tetapi sesi belum aktif. '
            'Coba masuk dengan email dan password tadi.');
      }
    } on AppFailure {
      rethrow;
    } catch (e) {
      throw AppFailure(messageFor(e));
    }
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    try {
      await _auth.signInWithPassword(email: email.trim(), password: password);
    } catch (e) {
      throw AppFailure(messageFor(e));
    }
  }

  @override
  Future<void> signOut() async {
    try {
      // Lokal saja: tetap berhasil tanpa internet.
      await _auth.signOut(scope: SignOutScope.local);
    } catch (e) {
      throw AppFailure(messageFor(e));
    }
  }
}
