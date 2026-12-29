import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/features/auth/reset_rules.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('cleanOtp membuang karakter non-angka dan memotong ke 10 digit', () {
    expect(cleanOtp(' 123-456 '), '123456');
    expect(cleanOtp('1234567890123'), '1234567890');
    expect(cleanOtp('abc'), '');
  });

  test('isOtp menerima 6-10 digit saja', () {
    expect(isOtp('12345'), isFalse);
    expect(isOtp('123456'), isTrue);
    expect(isOtp('12345678'), isTrue);
    expect(isOtp('1234567890'), isTrue);
    expect(isOtp('12345678901'), isFalse);
    expect(isOtp('12a456'), isFalse);
  });

  test('isResetEmail memvalidasi format dasar email', () {
    expect(isResetEmail('user@example.com'), isTrue);
    expect(isResetEmail('user@example'), isFalse);
    expect(isResetEmail('user example@a.com'), isFalse);
    expect(isResetEmail(''), isFalse);
  });

  test('resetPasswordError mengecek panjang dan kecocokan', () {
    expect(resetPasswordError('12345', '12345'), contains('minimal 6'));
    expect(resetPasswordError('123456', '654321'), contains('tidak sama'));
    expect(resetPasswordError('123456', '123456'), isNull);
  });

  test('resetSendError netral untuk error per akun', () {
    expect(resetSendError(null), isNull);
    expect(
      resetSendError(const AuthException('x', code: 'user_not_found')),
      isNull,
    );
    expect(
      resetSendError(
          const AuthException('x', code: 'over_email_send_rate_limit')),
      isNull,
    );
    expect(
      resetSendError(const AuthException('x', code: 'over_request_rate_limit')),
      'Terlalu sering mencoba. Tunggu beberapa menit.',
    );
    expect(
      resetSendError(const AuthRetryableFetchException(message: 'offline')),
      'Gagal terhubung. Periksa koneksi lalu coba lagi.',
    );
  });

  test('resetVerifyError membedakan offline, 429, dan kode salah', () {
    expect(
      resetVerifyError(const AuthRetryableFetchException(message: 'offline')),
      'Gagal terhubung. Periksa koneksi lalu coba lagi.',
    );
    expect(
      resetVerifyError(const AuthException('x', statusCode: '429')),
      'Terlalu sering mencoba. Tunggu beberapa menit.',
    );
    expect(
      resetVerifyError(const AuthException('x', statusCode: '400')),
      contains('Kode salah atau sudah kedaluwarsa'),
    );
  });

  test('resetUpdateError menandai sesi kedaluwarsa', () {
    expect(
      resetUpdateError(const AuthException('x', code: 'same_password')).expired,
      isFalse,
    );
    expect(
      resetUpdateError(const AuthException('x', code: 'weak_password')).expired,
      isFalse,
    );
    final expired = resetUpdateError(
      const AuthException('missing', statusCode: '401'),
    );
    expect(expired.expired, isTrue);
    expect(expired.message, contains('Sesi verifikasi berakhir'));
  });
}
