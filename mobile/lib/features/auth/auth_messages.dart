import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Batas tunggu simpan dan unggah; lewat dari ini dianggap gagal jaringan.
const kRequestTimeout = Duration(seconds: 30);

const _pesanJaringan = 'Tidak ada koneksi internet. Coba lagi.';
const _pesanUmum = 'Terjadi kesalahan. Coba lagi.';

/// Ubah error apa pun menjadi pesan bahasa Indonesia.
String authMessage(Object error) {
  if (error is AuthRetryableFetchException ||
      error is SocketException ||
      error is TimeoutException ||
      error.runtimeType.toString() == 'ClientException') {
    return _pesanJaringan;
  }
  if (error is AuthException) {
    switch (error.code) {
      case 'user_already_exists':
      case 'email_exists':
        return 'Email sudah terdaftar.';
      case 'invalid_credentials':
        return 'Email atau password salah.';
      case 'weak_password':
        return 'Password terlalu lemah. Minimal 6 karakter.';
      case 'over_request_rate_limit':
      case 'over_email_send_rate_limit':
        return 'Terlalu banyak percobaan. Tunggu sebentar.';
      case 'email_address_invalid':
        return 'Email tidak valid.';
      case 'signup_disabled':
        return 'Pendaftaran sedang ditutup.';
    }
    // Cadangan untuk respons tanpa kode.
    final text = error.message.toLowerCase();
    if (text.contains('already registered')) return 'Email sudah terdaftar.';
    if (text.contains('invalid login credentials')) {
      return 'Email atau password salah.';
    }
  }
  return _pesanUmum;
}
