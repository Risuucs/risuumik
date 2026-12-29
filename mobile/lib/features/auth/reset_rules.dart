/// Aturan formulir lupa kata sandi; sama dengan `web/src/lib/reset.ts`.
library;

import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Sama dengan halaman Daftar.
const kResetMinPassword = 6;
const kResetResendSeconds = 60;

/// Panjang OTP diatur di dashboard Supabase (6 sampai 10 digit).
const kOtpMin = 6;
const kOtpMax = 10;

const kResetNeutralMessage =
    'Jika email tersebut terdaftar, kode OTP telah dikirim ke kotak masuk atau folder Spam.';

const _offlineMessage = 'Gagal terhubung. Periksa koneksi lalu coba lagi.';
const _tooManyMessage = 'Terlalu sering mencoba. Tunggu beberapa menit.';

/// Buang spasi, strip, dan karakter lain hasil tempel dari email.
String cleanOtp(String raw) {
  final digits = raw.replaceAll(RegExp(r'\D'), '');
  return digits.length > kOtpMax ? digits.substring(0, kOtpMax) : digits;
}

bool isOtp(String code) =>
    RegExp('^\\d{$kOtpMin,$kOtpMax}\$').hasMatch(code);

bool isResetEmail(String email) =>
    RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email);

String? resetPasswordError(String password, String repeat) {
  if (password.length < kResetMinPassword) {
    return 'Kata sandi minimal $kResetMinPassword karakter.';
  }
  if (password != repeat) return 'Kedua kata sandi tidak sama.';
  return null;
}

bool _isOffline(Object error) {
  if (error is AuthRetryableFetchException ||
      error is SocketException ||
      error is TimeoutException ||
      error.runtimeType.toString() == 'ClientException') {
    return true;
  }
  if (error is AuthException && error.statusCode == '0') return true;
  return false;
}

/// Hasil permintaan kode. Hanya kegagalan yang berlaku untuk email apa pun
/// yang ditampilkan. Galat lain (jeda per akun, gagal kirim) hanya terjadi
/// pada email terdaftar, jadi diperlakukan seperti berhasil agar akun tidak
/// bisa ditebak.
String? resetSendError(Object? error) {
  if (error == null) return null;
  if (_isOffline(error)) return _offlineMessage;
  if (error is AuthException && error.code == 'over_request_rate_limit') {
    return _tooManyMessage;
  }
  return null;
}

String resetVerifyError(Object error) {
  if (_isOffline(error)) return _offlineMessage;
  if (error is AuthException && error.statusCode == '429') {
    return _tooManyMessage;
  }
  return 'Kode salah atau sudah kedaluwarsa. Periksa lagi atau kirim ulang kode.';
}

/// `expired`: sesi pemulihan hilang, ulangi dari langkah email.
({String message, bool expired}) resetUpdateError(Object error) {
  if (_isOffline(error)) return (message: _offlineMessage, expired: false);
  if (error is AuthException) {
    switch (error.code) {
      case 'same_password':
        return (
          message: 'Kata sandi baru harus berbeda dari yang lama.',
          expired: false,
        );
      case 'weak_password':
        return (
          message:
              'Kata sandi terlalu lemah. Pakai yang lebih panjang atau beragam.',
          expired: false,
        );
    }
    if (error.statusCode == '429') {
      return (message: _tooManyMessage, expired: false);
    }
    if (error.statusCode == '401' ||
        error.statusCode == '403' ||
        error is AuthSessionMissingException) {
      return (
        message: 'Sesi verifikasi berakhir. Minta kode baru.',
        expired: true,
      );
    }
  }
  return (message: 'Kata sandi gagal disimpan. Coba lagi.', expired: false);
}
