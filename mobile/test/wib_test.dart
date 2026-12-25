import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/core/wib.dart';

void main() {
  test('jam 17:00 UTC sudah hari berikutnya di WIB', () {
    expect(todayWib(DateTime.utc(2026, 12, 25, 17)), DateTime.utc(2026, 12, 26));
  });

  test('minggu dimulai hari Minggu, 7 hari', () {
    final w = weekOf(DateTime.utc(2026, 12, 25, 3)); // Jumat
    expect(w.length, 7);
    expect(w.first, DateTime.utc(2026, 12, 20));
    expect(w.last, DateTime.utc(2026, 12, 26));
  });

  test('Minggu WIB memulai minggu baru', () {
    expect(weekOf(DateTime.utc(2026, 12, 26, 17)).first,
        DateTime.utc(2026, 12, 27));
  });

  test('formatJoined memakai tanggal WIB', () {
    expect(formatJoined(DateTime.utc(2026, 12, 24, 17, 30)), '25 Des 2026');
    expect(formatJoined(DateTime.utc(2026, 1, 5, 1)), '5 Jan 2026');
  });

  group('accountAge', () {
    test('hari yang sama di WIB', () {
      expect(
          accountAge(DateTime.utc(2026, 12, 24, 17, 30),
              DateTime.utc(2026, 12, 25, 3)),
          '0 hr');
    });

    test('di bawah satu bulan', () {
      expect(accountAge(DateTime.utc(2026, 12, 15, 3), DateTime.utc(2026, 12, 25, 3)),
          '10 hr');
    });

    test('bulan dan hari', () {
      expect(accountAge(DateTime.utc(2026, 8, 15, 3), DateTime.utc(2026, 12, 25, 3)),
          '4 bln 10 hr');
    });

    test('jangkar bulan dijepit ke akhir bulan', () {
      expect(accountAge(DateTime.utc(2026, 1, 31, 3), DateTime.utc(2026, 3, 1, 3)),
          '1 bln 1 hr');
      expect(accountAge(DateTime.utc(2026, 1, 31, 3), DateTime.utc(2026, 2, 28, 3)),
          '1 bln 0 hr');
    });

    test('sebelum tanggal bergabung dianggap 0 hr', () {
      expect(accountAge(DateTime.utc(2026, 12, 25, 3), DateTime.utc(2026, 12, 20, 3)),
          '0 hr');
    });
  });
}
