/// Konfigurasi dari `--dart-define`. Hanya publishable key yang boleh ada di app.
class AppConfig {
  const AppConfig({required this.supabaseUrl, required this.publishableKey});

  static const fromEnvironment = AppConfig(
    supabaseUrl: String.fromEnvironment('SUPABASE_URL'),
    publishableKey: String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY'),
  );

  final String supabaseUrl;
  final String publishableKey;

  bool get hasSecretKey => publishableKey.startsWith('sb_secret_');

  bool get isValid =>
      supabaseUrl.startsWith('https://') &&
      publishableKey.isNotEmpty &&
      !hasSecretKey;

  /// Pesan untuk layar error; null bila konfigurasi valid.
  String? get problem {
    if (hasSecretKey) {
      return 'Kunci rahasia terdeteksi di app. Pakai publishable key saja.';
    }
    if (supabaseUrl.isEmpty || publishableKey.isEmpty) {
      return 'Konfigurasi Supabase kosong. Isi SUPABASE_URL dan '
          'SUPABASE_PUBLISHABLE_KEY saat build.';
    }
    if (!supabaseUrl.startsWith('https://')) {
      return 'SUPABASE_URL harus diawali https://.';
    }
    return null;
  }
}
