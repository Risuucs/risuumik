import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/core/config.dart';

void main() {
  test('konfigurasi valid', () {
    const c = AppConfig(
        supabaseUrl: 'https://x.supabase.co',
        publishableKey: 'sb_publishable_abc');
    expect(c.isValid, isTrue);
    expect(c.problem, isNull);
  });

  test('kosong tidak valid', () {
    const c = AppConfig(supabaseUrl: '', publishableKey: '');
    expect(c.isValid, isFalse);
    expect(c.problem, contains('SUPABASE_URL'));
  });

  test('kunci rahasia ditolak', () {
    const c = AppConfig(
        supabaseUrl: 'https://x.supabase.co', publishableKey: 'sb_secret_abc');
    expect(c.isValid, isFalse);
    expect(c.problem, contains('rahasia'));
  });

  test('URL tanpa https ditolak', () {
    const c = AppConfig(
        supabaseUrl: 'http://x.supabase.co',
        publishableKey: 'sb_publishable_abc');
    expect(c.isValid, isFalse);
  });
}
