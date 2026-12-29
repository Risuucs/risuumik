import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/features/admin/admin_rules.dart';
import 'package:risuumik/features/moderation/ban_rules.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  final now = DateTime.utc(2026, 12, 29, 10);

  test('formatRemainingBan membulatkan ke atas per menit', () {
    expect(formatRemainingBan(null, now), 'Permanen');
    expect(formatRemainingBan(now, now), 'Sudah berakhir');
    expect(
      formatRemainingBan(now.subtract(const Duration(minutes: 5)), now),
      'Sudah berakhir',
    );
    expect(
      formatRemainingBan(now.add(const Duration(seconds: 30)), now),
      'Sisa 1 menit',
    );
    expect(
      formatRemainingBan(now.add(const Duration(minutes: 60)), now),
      'Sisa 1 jam',
    );
    expect(
      formatRemainingBan(now.add(const Duration(minutes: 95)), now),
      'Sisa 1 jam 35 menit',
    );
    expect(
      formatRemainingBan(now.add(const Duration(hours: 26)), now),
      'Sisa 1 hari 2 jam',
    );
    expect(
      formatRemainingBan(now.add(const Duration(days: 7)), now),
      'Sisa 7 hari',
    );
  });

  test('isBanExpired dan banDurationLabel', () {
    expect(
      isBanExpired(const BanStatus(until: null, reason: null), now),
      isFalse,
    );
    expect(
      isBanExpired(
        BanStatus(until: now.subtract(const Duration(seconds: 1)), reason: null),
        now,
      ),
      isTrue,
    );
    expect(banDurationLabel(1), '1 Jam');
    expect(banDurationLabel(24), '24 Jam');
    expect(banDurationLabel(168), '7 Hari');
    expect(banDurationLabel(720), '30 Hari');
    expect(banDurationLabel(null), 'Permanen');
    expect(banDurationLabel(12), '12 jam');
  });

  test('formatWibDateTime dan isBannedError', () {
    expect(
      formatWibDateTime(DateTime.utc(2026, 12, 29, 10, 5)),
      '29 Des 2026 17:05 WIB',
    );
    expect(
      isBannedError(const PostgrestException(message: 'akun_diblokir')),
      isTrue,
    );
    expect(isBannedError(Exception('lainnya')), isFalse);
  });

  test('admin_rules memvalidasi EXP delta dan preview', () {
    expect(isValidExpDelta(null), isFalse);
    expect(isValidExpDelta(0), isFalse);
    expect(isValidExpDelta(100001), isFalse);
    expect(isValidExpDelta(-100001), isFalse);
    expect(isValidExpDelta(100000), isTrue);
    expect(isValidExpDelta(-100000), isTrue);

    expect(previewExp(50, -200), 0);
    expect(previewExp(1999999990, 100), kAdminMaxExp);
    expect(previewExp(100, 250), 350);

    expect(needsExpConfirm(-999), isFalse);
    expect(needsExpConfirm(-1000), isTrue);
    expect(needsExpConfirm(1000), isFalse);
  });

  test('formatNumberId dan moderationLogDetail', () {
    expect(formatNumberId(0), '0');
    expect(formatNumberId(1000), '1.000');
    expect(formatNumberId(-1250000), '-1.250.000');

    expect(moderationActionLabel('ban_user'), 'memblokir');
    expect(moderationLogDetail('adjust_exp', 500), '+500 EXP');
    expect(moderationLogDetail('adjust_exp', -100), '-100 EXP');
    expect(moderationLogDetail('ban_user', 168), '7 Hari');
    expect(moderationLogDetail('ban_user', null), 'Permanen');
    expect(moderationLogDetail('delete_message', null), '');
  });
}
