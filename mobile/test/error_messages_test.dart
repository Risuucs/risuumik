import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/core/error_messages.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('kode auth dipetakan ke pesan Indonesia', () {
    expect(messageFor(AuthApiException('x', code: 'user_already_exists')),
        'Email sudah terdaftar. Coba masuk.');
    expect(messageFor(AuthApiException('x', code: 'invalid_credentials')),
        'Email atau password salah.');
    expect(messageFor(AuthApiException('x', code: 'weak_password')),
        contains('Minimal 6'));
    expect(
        messageFor(
            AuthApiException('x', code: 'over_email_send_rate_limit')),
        contains('Terlalu banyak'));
  });

  test('cadangan lewat teks pesan bila tanpa kode', () {
    expect(messageFor(AuthException('User already registered')),
        'Email sudah terdaftar. Coba masuk.');
    expect(messageFor(AuthException('Invalid login credentials')),
        'Email atau password salah.');
  });

  test('tanpa internet', () {
    expect(messageFor(const SocketException('x')), pesanJaringan);
    expect(messageFor(TimeoutException('x')), pesanJaringan);
  });

  test('AppFailure dan error tak dikenal', () {
    expect(messageFor(const AppFailure('halo')), 'halo');
    expect(messageFor(StateError('x')), pesanUmum);
  });
}
