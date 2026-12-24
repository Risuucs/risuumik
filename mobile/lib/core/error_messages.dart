import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Kesalahan dengan pesan siap tampil (bahasa Indonesia).
class AppFailure implements Exception {
  const AppFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

const pesanJaringan =
    'Tidak ada koneksi internet. Periksa jaringan, lalu coba lagi.';
const pesanUmum = 'Terjadi kesalahan. Coba lagi.';

/// Ubah error apa pun menjadi pesan bahasa Indonesia.
String messageFor(Object error) {
  if (error is AppFailure) return error.message;
  if (error is SocketException ||
      error is TimeoutException ||
      error is AuthRetryableFetchException ||
      error.runtimeType.toString() == 'ClientException') {
    return pesanJaringan;
  }
  if (error is AuthException) return _authMessage(error);
  return pesanUmum;
}

String _authMessage(AuthException e) {
  final code = e.code;
  final text = e.message.toLowerCase();
  switch (code) {
    case 'user_already_exists':
    case 'email_exists':
      return 'Email sudah terdaftar. Coba masuk.';
    case 'invalid_credentials':
      return 'Email atau password salah.';
    case 'weak_password':
      return 'Password terlalu lemah. Minimal 6 karakter.';
    case 'over_request_rate_limit':
    case 'over_email_send_rate_limit':
      return 'Terlalu banyak percobaan. Tunggu sebentar, lalu coba lagi.';
    case 'email_address_invalid':
    case 'validation_failed':
      return 'Format email tidak valid.';
    case 'signup_disabled':
      return 'Pendaftaran sedang ditutup.';
  }
  // Cadangan untuk respons tanpa kode.
  if (text.contains('already registered') || text.contains('already exists')) {
    return 'Email sudah terdaftar. Coba masuk.';
  }
  if (text.contains('invalid login credentials')) {
    return 'Email atau password salah.';
  }
  if (text.contains('rate limit')) {
    return 'Terlalu banyak percobaan. Tunggu sebentar, lalu coba lagi.';
  }
  return pesanUmum;
}
