import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/features/auth/auth_messages.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('kode auth dipetakan ke pesan Indonesia', () {
    expect(authMessage(const AuthException('x', code: 'user_already_exists')),
        'Email sudah terdaftar.');
    expect(authMessage(const AuthException('x', code: 'invalid_credentials')),
        'Email atau password salah.');
    expect(authMessage(const AuthException('x', code: 'weak_password')),
        contains('Minimal 6'));
    expect(
        authMessage(const AuthException('x', code: 'over_request_rate_limit')),
        contains('Terlalu banyak'));
  });

  test('cadangan lewat teks pesan bila tanpa kode', () {
    expect(authMessage(const AuthException('User already registered')),
        'Email sudah terdaftar.');
    expect(authMessage(const AuthException('Invalid login credentials')),
        'Email atau password salah.');
  });

  test('tanpa internet', () {
    expect(authMessage(AuthRetryableFetchException()),
        'Tidak ada koneksi internet. Coba lagi.');
    expect(authMessage(const SocketException('x')),
        'Tidak ada koneksi internet. Coba lagi.');
    expect(authMessage(TimeoutException('x')),
        'Tidak ada koneksi internet. Coba lagi.');
  });

  test('error tak dikenal', () {
    expect(authMessage(Exception('apa saja')), 'Terjadi kesalahan. Coba lagi.');
  });
}
