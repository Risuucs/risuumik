import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config.dart';

/// Repository pemulihan kata sandi lewat OTP.
abstract class PasswordResetRepository {
  Future<void> sendOtp(String email);
  Future<void> verifyOtp({required String email, required String token});
  Future<void> updatePassword(String password);
  Future<void> signOutGlobal();
  void dispose();
}

/// Memakai klien Supabase terpisah dengan sesi hanya di memori
/// (`AuthFlowType.implicit`) agar langkah sandi baru tidak bisa dibuka tanpa
/// verifikasi OTP dan tidak menimpa sesi utama aplikasi.
class SupabasePasswordResetRepository implements PasswordResetRepository {
  SupabasePasswordResetRepository(this._client);

  factory SupabasePasswordResetRepository.fromConfig(AppConfig config) {
    return SupabasePasswordResetRepository(
      SupabaseClient(
        config.supabaseUrl,
        config.publishableKey,
        authOptions: const AuthClientOptions(
          authFlowType: AuthFlowType.implicit,
          autoRefreshToken: false,
        ),
      ),
    );
  }

  final SupabaseClient _client;

  @override
  Future<void> sendOtp(String email) async {
    await _client.auth.resetPasswordForEmail(email);
  }

  @override
  Future<void> verifyOtp({required String email, required String token}) async {
    await _client.auth.verifyOTP(
      email: email,
      token: token,
      type: OtpType.recovery,
    );
  }

  @override
  Future<void> updatePassword(String password) async {
    await _client.auth.updateUser(UserAttributes(password: password));
  }

  @override
  Future<void> signOutGlobal() async {
    // Cabut semua sesi: perangkat lain yang mungkin dipakai orang lain ikut keluar.
    await _client.auth.signOut(scope: SignOutScope.global);
  }

  @override
  void dispose() {
    _client.dispose();
  }
}
