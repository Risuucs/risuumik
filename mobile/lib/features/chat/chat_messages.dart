import 'package:supabase_flutter/supabase_flutter.dart';

import '../auth/auth_messages.dart';

/// 1-500 karakter setelah trim, dihitung per rune seperti `length()` Postgres.
String? validateChat(String? value) {
  final v = (value ?? '').trim();
  if (v.isEmpty) return 'Pesan tidak boleh kosong.';
  if (v.runes.length > 500) return 'Pesan maksimal 500 karakter.';
  return null;
}

String chatErrorMessage(Object error) {
  if (error is PostgrestException) {
    switch (error.message) {
      case 'slow_mode_active':
        return 'Slow mode aktif. Tunggu 10 detik sebelum mengirim lagi.';
      case 'chat_terlalu_cepat':
        return 'Terlalu cepat. Tunggu 3 detik.';
      case 'chat_batas_menit':
        return 'Maksimal 20 pesan per menit.';
      case 'pesan_kosong':
        return 'Pesan tidak boleh kosong.';
      case 'akun_diblokir':
        return 'Akun sedang diblokir.';
    }
  }
  return authMessage(error);
}

/// URL avatar user lain hanya boleh dari bucket `avatars` project ini, agar
/// gambar tidak bisa dipakai melacak IP pembaca chat.
String? safeAvatarUrl(String? url, String supabaseUrl) {
  if (url == null) return null;
  final lower = url.toLowerCase();
  for (final bad in ['..', '\\', '%2e', '%2f', '%5c']) {
    if (lower.contains(bad)) return null;
  }
  final uri = Uri.tryParse(url);
  final base = Uri.tryParse(supabaseUrl);
  if (uri == null || base == null) return null;
  if (uri.scheme != 'https' ||
      uri.host != base.host ||
      uri.port != base.port ||
      uri.userInfo.isNotEmpty ||
      !uri.path.startsWith('/storage/v1/object/public/avatars/')) {
    return null;
  }
  return uri.toString();
}
